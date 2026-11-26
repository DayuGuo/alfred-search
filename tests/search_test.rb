# encoding: UTF-8
require 'minitest/autorun'
require 'stringio'
load File.expand_path('../workflow/Search.alfredui/scripts/search', __dir__)

class SearchTest < Minitest::Test
  REQUEST = 'local01234567890123456789'

  def test_offline_mode_blocks_render_login_and_browser
    %w[google kagi].each do |engine|
      %w[render login browser].each do |action|
        response = SearchUI.web('Private filename', engine, '0', action)
        refute_match(/Private|https?:|webkitview|"open"/, JSON.generate(response))
      end
    end
  end

  def test_query_is_one_url_parameter
    term = "胶片 & + # % /\n{var:x}"
    %w[kagi google].each do |engine|
      url = URI(SearchUI.web_url(term, engine))
      assert_equal 'https', url.scheme
      assert_equal [['q', term]], URI.decode_www_form(url.query)
    end
  end

  def test_invalid_engine_never_sends_the_query
    %w[render login browser toggle].each do |action|
      response = SearchUI.web('Private filename','invalid','1',action)
      refute_match(/Private|https?:|webkitview|"open"|"pulse"/, JSON.generate(response))
    end
  end

  def test_local_badges_for_finder_devonthink_and_merged_rows
    finder = {'path'=>'/tmp/a','title'=>'A'}
    devon = {'uuid'=>'b','title'=>'B'}
    shared = {'path'=>'/tmp/c','uuid'=>'c','title'=>'C','both'=>true}
    Providers.stub(:search, [[finder,devon,shared],[]]) do
      content = SearchUI.results('test','all',REQUEST).dig('replace','ids').values.first['components']
      rows = content.first.dig('data','src')
      assert_equal %w[F D D], rows.map { |r| r['origin.text'] }
      assert_equal ['Finder','DEVONthink','DEVONthink + Finder'], rows.map { |r| r['origin.tooltip'] }
      assert_includes content.last['text'], 'Finder 2 / DEVONthink 2'
    end
  end

  def test_spotlight_timeout_preserves_completed_matches
    partial = lambda do |_, _, &reader|
      reader.call(StringIO.new("/tmp/first.pdf\0/tmp/second.pdf\0"))
      raise Timeout::Error
    end
    Providers.stub(:child, partial) do
      rows, note = Providers.spotlight('test')
      assert_equal %w[first.pdf second.pdf], rows.map { |r| r['title'] }
      assert_equal 'Spotlight 超时', note
    end
  end

  def test_search_generations_isolate_early_and_final_replies
    first = SearchUI.begin_search('same')
    second = SearchUI.begin_search('same')
    id = first.dig('variables','local_id')
    refute_equal id, second.dig('variables','local_id')
    container = first.dig('replace','ids','listHost','components',0)
    assert_equal id, container['id']
    assert_equal id + 'early', container.dig('components',0,'id')
    row = {'path'=>'/tmp/name','title'=>'name','identity'=>'/tmp/name'}
    Providers.stub(:spotlight, [[row],nil]) do
      result = SearchUI.results('name','all',id,true)
      @early_list = result.dig('replace','ids',id+'early','components',0)
      assert_equal ['F'], @early_list.dig('data','src').map { |r| r['origin.text'] }
    end
    Providers.stub(:search, [[row.merge('uuid'=>'record','both'=>true)],[]]) do
      final = SearchUI.results('name','all',id)
      list = final.dig('replace','ids',id,'components',0)
      assert_equal @early_list.dig('data','src',0,'uid'), list.dig('data','src',0,'uid')
      assert_equal '{var:local_selection}', list.fetch('select')
      refute_includes final.to_json, id + 'early'
    end
    assert_empty SearchUI.results('name','devon',id,true)
    assert_empty SearchUI.results('','all',id,true)
  end

  def test_repeated_queries_skip_rebuilding_the_window
    offline = SearchUI.query_start('private','google','0','no','overlayInitial','306','off')
    assert_equal ['listHost'], offline.dig('replace','ids').keys
    refute offline.key?('pulse')
    refute offline.key?('update')
    online = SearchUI.query_start('test','kagi','1','yes','overlayInitial','260','list')
    assert online.dig('replace','ids','listHost')
    assert_equal SearchUI.web_url('test','kagi'), online.dig('update','ids','webContent','src')
    refute online.dig('update','relayout')
    refute online.dig('update','ids').key?('webSurface')
    assert_equal 'collect', online.dig('pulse','args',0)
  end

  def test_dedup_uses_file_identity_and_retains_record_link
    Dir.mktmpdir do |dir|
      path = File.join(dir,'Study.pdf')
      File.write(path,'test')
      alias_path = path + '-symlink'
      File.symlink(path,alias_path)
      finder = {'title'=>'Study.pdf','path'=>path}
      devon = {'title'=>'Study','path'=>alias_path,'uuid'=>'a'}
      fulltext = {'title'=>'Methods','path'=>'','uuid'=>'b'}
      other = {'title'=>'Study notes','path'=>'','uuid'=>'c'}
      [finder,devon].permutation.each do |dup|
        rows = Providers.rank([fulltext,other,*dup], 'study')
        assert_equal %w[a c b], rows.map { |r| r['uuid'] }
        assert rows.first['both']
      end
    end
  end

  def test_file_links_round_trip_and_sensitive_packages_are_excluded
    path = "/tmp/文 件#%'?.pdf"
    data = Base64.strict_encode64(JSON.generate('path'=>path))
    link = SearchUI.local_action('copy', data).dig('copy','src')
    assert_equal path, URI::DEFAULT_PARSER.unescape(URI(link).path)
    data = Base64.strict_encode64(JSON.generate('path'=>'/tmp/x.dtBase2/Files/a'))
    refute SearchUI.local_action('copy', data).key?('copy')
    refute SearchUI.local_action('copy','').key?('copy')
  end

  def test_double_click_opens_existing_file_or_devonthink_record
    event = SearchUI::RESULTS.dig('cell','root','events',0)
    assert_equal 'doubleclicked', event['triggers']
    assert_equal ['item','open','{value:results.selected.payload}'], event.dig('action','args')
    Dir.mktmpdir do |dir|
      path = File.join(dir, '研究 100% #.pdf')
      File.write(path, 'fixture')
      uuid = '00000000-0000-0000-0000-000000000001'
      [nil, uuid].each do |record|
        data = Base64.strict_encode64(JSON.generate('path'=>path,'uuid'=>record))
        assert_equal({'type'=>'file','src'=>path}, SearchUI.local_action('open', data)['open'])
      end
      File.unlink(path)
      data = Base64.strict_encode64(JSON.generate('path'=>path,'uuid'=>uuid))
      assert_equal "x-devonthink-item://#{uuid}", SearchUI.local_action('open', data).dig('open','src')
      missing = Base64.strict_encode64(JSON.generate('path'=>path))
      refute SearchUI.local_action('open', missing).key?('open')
    end
  end

  def test_kagi_login_uses_only_the_kagi_entry_point
    response = SearchUI.web('local words','kagi','1','login')
    assert_equal 'https://kagi.com/signin', response.dig('replace','ids','webContent','src')
    refute_includes JSON.generate(response), 'local words'
  end

  def test_web_rows_share_the_local_cell_and_only_act_on_web_links
    id = 'overlay12345678901234567890'
    rows = [{'title'=>'Article', 'url'=>'https://example.org/one'},
            {'title'=>'Local', 'url'=>'file:///tmp/x'},
            {'title'=>'Credentials', 'url'=>'https://person@example.org/'}]
    %w[kagi google].each do |engine|
      pane = WebResults.display(id, engine, {'status'=>'ok','rows'=>rows}).dig('replace','ids',id)
      list, status = pane.dig('components',0,'components')
      local = SearchUI::RESULTS.fetch('cell')
      assert_equal local.reject { |k,_| k == 'root' }, list['cell'].reject { |k,_| k == 'root' }
      assert_equal local['root'].reject { |k,_| k == 'events' }, list.dig('cell','root').reject { |k,_| k == 'events' }
      event = list.dig('cell','root','events',0)
      assert_equal 'doubleclicked', event['triggers']
      assert_equal 'open-web-row', event.dig('action','args',0)
      assert_equal 'bottom', status.dig('constraints','region')
      listed = list.dig('data','src')
      assert_equal [['Article',engine[0].upcase,'example.org/one']],
                   listed.map { |r| r.values_at('title.text','origin.text','detail.text') }
      link = listed.first.fetch('link')
      assert_equal engine.capitalize, listed.first['origin.tooltip']
      assert_equal 'https://example.org/one', WebResults.link_action(link,false).dig('open','src')
      assert_equal 'https://example.org/one', WebResults.link_action(link,true).dig('copy','src')
    end
    assert_empty WebResults.link_action(Base64.strict_encode64('file:///tmp/x'),false)
    assert_empty WebResults.link_action(Base64.strict_encode64('javascript:alert(1)'),true)
  end

  def test_both_engines_start_in_list_mode_and_toggle_without_navigating
    %w[kagi google].each do |engine|
      query = 'hello + 世界'
      first = SearchUI.web(query,engine,'1','render')
      id = first.dig('variables','overlay_id')
      assert_equal 'list', first.dig('variables','web_mode')
      assert_equal ['collect',Base64.strict_encode64(query),engine,id], first.dig('pulse','args')
      page = SearchUI.web(query,engine,'1','toggle','yes',id,'306','list')
      assert_equal 'page', page.dig('variables','web_mode')
      refute page.key?('pulse')
      back = SearchUI.web(query,engine,'1','toggle','yes',page.dig('variables','overlay_id'),'306','page')
      assert_equal 'list', back.dig('variables','web_mode')
      refute_equal id, back.dig('variables','overlay_id')
      [page,back].each do |response|
        refute response.dig('update','ids').key?('webContent')
        refute response.dig('replace','ids').key?('webContent')
      end
      refute SearchUI.web(query,engine,'0','render').key?('pulse')
      refute SearchUI.web('',engine,'1','render').key?('pulse')
    end
  end

  def test_new_query_invalidates_native_overlay_and_offline_expands_library
    old = 'overlayInitial'
    first = SearchUI.web('a','kagi','1','render','no',old)
    second = SearchUI.web('b','kagi','0','render','yes',first.dig('variables','overlay_id'))
    refute_equal first.dig('variables','overlay_id'), second.dig('variables','overlay_id')
    assert second.dig('update','ids','webPanel','hidden')
    assert_equal 'centre', second.dig('update','ids','library','constraints','region')
    refute second.dig('update','ids','nativeButton','enabled')
  end

  def test_full_text_ties_preserve_devonthink_relevance
    z = {'uuid'=>'z','title'=>'Zulu','score'=>0.95,'path'=>''}
    a = {'uuid'=>'a','title'=>'Alpha','score'=>0.14,'path'=>''}
    assert_equal %w[z a], Providers.rank([a,z], '본문').map { |r| r['uuid'] }
  end

end
