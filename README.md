# Alfred Search

**English** · [简体中文](README.zh-CN.md) · [Download the workflow](https://github.com/DayuGuo/alfred-search/releases/latest/download/Alfred-Search.alfredworkflow)

Search your Mac, your DEVONthink library and the web from Alfred’s main window. Type `asearch` followed by a query. Local results fill the window by default. Enable web search to see Google or Kagi alongside them, with the same keyboard-friendly result rows. The workflow interface is in Simplified Chinese.

![Alfred showing Finder results on the left and Kagi results on the right for Spotlight](docs/screenshots/search-results.png)

## Install and try it

1. Install Alfred 6 with the Powerpack. Download the `.alfredworkflow` file above, double-click it and choose **Import** in Alfred.
2. Invoke Alfred and try `asearch meeting notes`. Spotlight searches file names and indexed text. To include DEVONthink, launch DEVONthink 4, open a database and allow Alfred to control it when macOS asks.
3. Double-click a file to open it in its default app, or press ⌘Y to preview it. Records stored inside a DEVONthink database open in DEVONthink.

![Typing asearch Spotlight in Alfred selects the Alfred Search workflow](docs/screenshots/launcher.png)

For example, search for the name of a PDF, then try a distinctive phrase from its text. The first filename matches can be opened while the full-text search is still running. Scanned PDFs need an indexed text layer to match their contents.

## Web search

Open the gear beside the query, or go to **Alfred Preferences → Workflows → Alfred Search → Configure Workflow…**. Check **启用联网搜索** (Enable web search), select Google or Kagi, save and reopen the workflow. This setting also applies to Fallback and link-triggered searches.

![Alfred Search settings with web search enabled and Kagi selected](docs/screenshots/web-settings.png)

Web results appear in the right column. Each row shows the page title and destination. Double-click a result to open it in your default browser. Choose **原网页** (Original page) for a consent screen, login or result that the native list could not read. **结果列表** (Results list) returns to the list using the loaded page.

For Kagi, choose **登录 Kagi** and sign in to your existing subscription inside Alfred. Alfred’s WebKit manages this session separately from your default browser. The workflow uses the Kagi website without a paid search API. **⌘↩** opens the search in your browser if you prefer its existing session. [Kagi session documentation](https://help.kagi.com/kagi/privacy/private-browser-sessions.html)

The native web list uses a bundled Accessibility helper to read result headings and links from Alfred’s WebKit view. macOS may ask you to allow Alfred in **System Settings → Privacy & Security → Accessibility**. The helper in v1.4.0 is not Developer ID signed and notarized. If macOS blocks it, use **原网页** or ⌘↩. Changes to search-engine markup can also affect which results appear.

## Fallback and search links

To search without a keyword, open **Alfred Preferences → Features → Default Results → Setup fallback results** and add **+ → Workflow Triggers → Alfred Search**. When a query triggers your fallbacks, select **Alfred Search** to carry it into the search window. [Alfred Fallback instructions](https://www.alfredapp.com/help/features/default-results/fallback-searches/)

For a custom search or another launcher, use this template and percent-encode the query as one URL parameter. For example, replace `{query}` with `meeting%20notes`. [Alfred External Trigger documentation](https://www.alfredapp.com/help/workflows/triggers/external/)

```text
alfred://runtrigger/local.alfredsearch.workflow/search/?argument={query}
```

## Keyboard controls

| Action | Shortcut |
| --- | --- |
| Select a local result | ↑ / ↓ or ⌃P / ⌃N |
| Open the selected local result | ↩ in the search field, or double-click the row |
| Quick Look / reveal / copy local link | ⌘Y / ⌘⇧R / ⌘⇧C |
| Focus the search field / refresh local results | ⌘L / ⌘R |
| Select a web result | ⌥↑ / ⌥↓ |
| Open the selected web result / copy its URL | ⌘O / ⌘⌥C |
| Toggle original page and native results | ⌘⇧K |
| Open the current search in your browser | ⌘↩ |
| Close the search window | Esc |

The menus above the local list filter by source and set the column width. **F**, **D**, **K** and **G** stand for Finder (Spotlight), DEVONthink, Kagi and Google. A file found by both local sources appears once, marked **D**. Hover over its letter for the full source names.

## Search behavior and privacy

- Spotlight and DEVONthink use their existing indexes. Filename matches can appear first (up to 12). The full search considers up to 70 Spotlight candidates and 32 DEVONthink candidates, merges linked files by path and returns up to 100 rows. Exact names outrank prefixes and substrings. Source counts include shared hits.
- Local-only is the default. After you enable web search, the selected engine receives your query when you pause typing. For a sensitive search, disable web search and reopen the workflow first.
- Local result lists, file paths and document contents stay on your Mac. Quick Look may temporarily export a selected DEVONthink record. The workflow has no telemetry, separate index, query-history store or AI service dependency. Alfred, WebKit and each website manage their own history and sessions.

## Build and test

The installable archive includes the UI, scripts and universal macOS helper for Apple Silicon and Intel. For a source build, use macOS with Command Line Tools, the system Ruby and Python 3.

```sh
/usr/bin/ruby tests/search_test.rb
tools/build-helper.sh
python3 tools/package.py
unzip -t 'dist/Alfred Search.alfredworkflow'
```

The layout and interaction definitions are in `workflow/Search.alfredui/`. Its `scripts/` directory contains the local providers, ranking, file actions and web renderer. The helper’s Objective-C source is in `tools/kagi-visible.m`. The native interface, file actions and session persistence were tested on macOS with Alfred 6.0.1 and DEVONthink 4.4.2. Local fixture pages cover Google and Kagi extraction and switching back to the original page.

Developed with assistance from OpenAI Codex. The implementation uses the Alfred UI Toolkit and drew on the DEVONthink workflow listed here. [Alfred UI Toolkit](https://www.alfredapp.com/help/alfredui/) · [WebKitView](https://www.alfredapp.com/help/alfredui/components/webkitview/) · [DEVONthink 4 Portal](https://github.com/zeitlings/alfred-devonthink)
