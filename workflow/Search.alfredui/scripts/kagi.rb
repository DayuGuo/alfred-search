# frozen_string_literal: true
require 'securerandom'

module WebResults
  extend self
  ENGINES = {'kagi'=>'Kagi', 'google'=>'Google'}.freeze
  STATUS = {
    'permission'=>'请在系统「辅助功能」中允许 Alfred，或点「原网页」查看结果。',
    'page'=>'可点「原网页」完成登录或验证，再切回结果列表。',
    'empty'=>'未找到可识别的结果标题，可查看原网页。',
    'unavailable'=>'网页尚未就绪，可查看原网页后重试。'
  }.freeze
  PANE = JSON.parse(File.read(File.join(__dir__, '../components/kagi-list.json')))

  def prepare(response, query, engine, old_id, mode, collect)
    id = 'overlay' + SecureRandom.hex(10)
    ids = response.fetch('update').fetch('ids')
    raw = mode == 'page'
    strip = {'region'=>'top','size'=>{'height'=>1}}
    centre = {'region'=>'centre'}
    if response.fetch('update')['relayout']
      ids['webSurface'] = {'constraints'=>raw ? centre : strip}
      ids['nativeSurface'] = {'hidden'=>raw, 'constraints'=>raw ? strip : centre}
    end
    ids['nativeButton'] = {'text'=>raw ? '结果列表' : '原网页', 'enabled'=>!query.empty? && mode != 'off'}
    ids['webHeading'] = {'text'=>ENGINES.fetch(engine,'网页')}
    response['variables'].merge!('overlay_id'=>id,'web_mode'=>mode)
    pending = SearchUI.label(collect ? '正在搜索…' : '输入关键词后显示网页结果',id)
    (response['replace'] ||= {'ids'=>{}})['ids'][old_id] = pending
    if collect
      # Literal, opaque args prevent Alfred from interpreting a query as a placeholder.
      response['pulse'] = {'src'=>'scripts/search','args'=>['collect',Base64.strict_encode64(query),engine,id],
                           'interval'=>0,'now'=>true}
    end
    response
  end

  def read(encoded, engine, id)
    return {} unless ENGINES.key?(engine) && id.to_s.match?(/\Aoverlay[0-9a-f]{20}\z/)
    query = Base64.strict_decode64(encoded).force_encoding('UTF-8')
    return {} if query.empty? || !query.valid_encoding?
    raw = Providers.child([File.join(__dir__,'kagi-visible'),engine,query],12) { |io| io.read }
    display(id, engine, JSON.parse(raw))
  rescue JSON::ParserError, Providers::Unavailable, SystemCallError, Timeout::Error
    display(id, engine, {'rows'=>[], 'status'=>'unavailable'})
  end

  def http_url(value)
    uri = URI.parse(value)
    uri if uri.is_a?(URI::HTTP) && uri.host && !uri.userinfo
  rescue URI::InvalidURIError
    nil
  end

  def display(id, engine, snapshot)
    rows = []
    snapshot.fetch('rows').each do |row|
      uri = http_url(row.fetch('url'))
      next unless uri
      link = Base64.strict_encode64(uri.to_s)
      rows << {'uid'=>link, 'link'=>link, 'title.text'=>SearchUI.literal(row.fetch('title')),
               'detail.text'=>SearchUI.literal(uri.to_s.sub(%r{\Ahttps?://},'')),
               'origin.text'=>ENGINES.fetch(engine)[0], 'origin.tooltip'=>ENGINES.fetch(engine),
               'origin.colour'=>'systemBlueColor'}
    end
    pane = Marshal.load(Marshal.dump(PANE))
    pane['id'] = id
    content, buttons = pane.fetch('components')
    list, status = content.fetch('components')
    cell = SearchUI::RESULTS.fetch('cell')
    root = cell.fetch('root').merge(list.fetch('cell').fetch('root'))
    list['cell'] = cell.merge('root'=>root)
    list['data']['src'] = rows
    list['placeholder'] = STATUS.fetch(snapshot['status'],STATUS['unavailable']) if rows.empty?
    status['text'] = "#{rows.size} 个网页结果"
    buttons['components'].each { |b| b['enabled'] = !rows.empty? }
    SearchUI.replace(id,pane)
  end

  def link_action(encoded, copy)
    url = http_url(Base64.strict_decode64(encoded))
    return {} unless url
    copy ? {'copy'=>{'type'=>'text','src'=>url.to_s}} : {'open'=>{'type'=>'url','src'=>url.to_s}}
  rescue ArgumentError
    {}
  end
end
