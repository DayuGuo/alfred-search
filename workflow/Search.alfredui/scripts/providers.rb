# frozen_string_literal: true
require 'json'
require 'uri'
require 'timeout'

module Providers
  HERE = File.dirname(__FILE__)
  LIMIT = 70
  PACKAGE = %r{\.(?:dtBase2|dtBase|dtSparse|dtArchive|dtCloud)(?:/|\z)}i

  class Unavailable < StandardError; end

  # Read only the capped result stream. Closing the pipe also stops a verbose
  # mdfind; terminate and reap a child even if a provider stalls or times out.
  def self.child(argv, seconds)
    read, write = IO.pipe
    pid = Process.spawn(*argv, out: write, err: File::NULL, in: File::NULL)
    write.close
    Timeout.timeout(seconds) do
      result = yield read
      # EOF means the process completed normally. For a capped stream the
      # caller stops early and the ensure block reaps the remaining writer.
      unless result == :capped
        _, status = Process.wait2(pid)
        pid = nil
        raise Unavailable unless status.success?
      end
      result
    end
  ensure
    write.close if write && !write.closed?
    read.close if read && !read.closed?
    if pid
      begin
        Process.kill('KILL', pid) unless Process.waitpid(pid, Process::WNOHANG)
        Process.waitpid(pid)
      rescue Errno::ESRCH, Errno::ECHILD
      end
    end
  end

  def self.spotlight(query, filenames_only: false)
    terms = query.split.map do |word|
      literal = word.gsub(/["\\*?]/) { |c| "\\#{c}" }
      filename = %Q{kMDItemFSName == "*#{literal}*"cd}
      filenames_only ? filename : %Q{(#{filename} || kMDItemTextContent == "*#{literal}*"cd)}
    end
    limit = filenames_only ? 12 : LIMIT
    rows = []
    note = nil
    begin
      child(['/usr/bin/mdfind', '-0', terms.join(' && ')], filenames_only ? 1 : 5) do |out|
        out.each_line("\0") do |raw|
          path = raw.chomp("\0").force_encoding('UTF-8')
          next unless path.valid_encoding? && path.start_with?('/') && !PACKAGE.match?(path)
          rows << {'path'=>path, 'title'=>File.basename(path), 'location'=>File.dirname(path)}
          break if rows.size >= limit
        end
        rows.size >= limit ? :capped : :done
      end
    rescue Timeout::Error
      note = 'Spotlight 超时'
    rescue SystemCallError, Unavailable
      note = 'Spotlight 不可用'
    end
    [rows, note]
  end

  def self.devon(query)
    argv = ['/usr/bin/osascript', '-l', 'JavaScript', File.join(HERE, 'devonthink.js'), 'search', query]
    raw = child(argv, 9) { |out| out.read }
    data = JSON.parse(raw)
    [data.fetch('rows'), data['note']]
  rescue Timeout::Error
    [[], 'DEVONthink 超时，请检查自动化授权后重试']
  rescue JSON::ParserError, KeyError, SystemCallError, Unavailable
    [[], 'DEVONthink 不可用，请检查安装和自动化权限']
  end

  def self.search(query, source)
    names = source == 'all' ? [:spotlight, :devon] : [source == 'devon' ? :devon : :spotlight]
    tasks = names.map { |name| Thread.new { public_send(name, query) } }
    results = tasks.map(&:value)
    [rank(results.flat_map(&:first), query), results.map(&:last).compact]
  end

  def self.rank(rows, query)
    merged = {}
    rows.each do |row|
      path = row['path'].to_s
      path = '' if PACKAGE.match?(path)
      row = row.merge('path'=>path)
      key = if path.empty?
              row['uuid']
            else
              begin
                File.realpath(path)
              rescue SystemCallError
                File.expand_path(path)
              end
            end
      next unless key
      row['identity'] = key
      existing = merged[key]
      if existing
        preferred = row['uuid'] ? row : existing
        merged[key] = preferred.merge('both'=>true) if row.key?('uuid') != existing.key?('uuid')
      else
        merged[key] = row
      end
    end
    term = query.downcase
    words = term.split
    tiers = merged.values.group_by do |row|
      names = [row['title'],row['filename']].compact.map(&:downcase)
      if names.any? { |s| s == term || File.basename(s, '.*') == term }
        0
      elsif names.any? { |s| s.start_with?(term) }
        1
      elsif names.any? { |s| s.include?(term) }
        2
      elsif names.any? { |s| words.all? { |w| s.include?(w) } }
        3
      else
        4
      end
    end
    tiers.keys.sort.flat_map do |tier|
      devon, finder = tiers[tier].partition { |row| row['uuid'] }
      devon.sort_by! { |row| [-row['score'].to_f, row['title'].downcase, row['uuid']] }
      # Keep Spotlight's supplied order within each match tier.
      (0...[devon.size, finder.size].max).flat_map { |i| [devon[i], finder[i]].compact }
    end.first(100)
  end
end
