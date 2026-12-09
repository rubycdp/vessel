# Changelog

## 0.5.0 (unreleased)

### Breaking

* Logs go to `$stderr` at the info level instead of `$stdout` at the debug
  level, and `$stdout.sync` is no longer set globally.

### Added

* An `errors` stats counter.
* The log level can be set with the `log_level` setting, the `VESSEL_LOG_LEVEL`
  environment variable or the `--log-level` CLI option.
* `Vessel.logger=` to log somewhere else.

### Changed

* `Ctrl+C` and `SIGTERM` stop a run gracefully, finishing the pages that are
  loading and skipping the rest. A second `Ctrl+C` stops it at once.
* `info` and `before_stop` are called when the run ends instead of at exit.
* An error raised in a handler is passed to `on_error`. By default `on_error`
  logs the error, raising there aborts the run and `run` re-raises it.

### Deprecated

Each warns once for every place it's used and will be removed in 1.0:

* `Vessel::Crawler`, use `Vessel::Cargo`.
* The `callback:` request option and `Request#callback`, `Response#callback`,
  use `handler`.
* `uri_encode` and `uri_decode`, use `url_encode` and `url_decode`.

### Fixed

* A run never ended when the item block returned `nil`, as in
  `run { |i| puts i }`.
* `run(settings)` merged the settings into the class for good, and the cookies a
  run received were sent by the next runs. Every run now gets its own copy of
  the settings.
* The cookies of a response replaced all the cookies of the run, so the cookies
  of the pages handled before were lost. They're merged by name, domain and path.
* A network error no longer restarts the browser, which broke the pages other
  threads were loading. The url is retried in a new page.

## 0.4.0 (2026-12-08)

### Breaking

* Mechanize is a sibling dependency, add `gem "mechanize"` to your Gemfile to
  use the `:mechanize` driver. It used to be a hard dependency of Vessel and
  pulled its transitive gems into every project, even the ones that crawl with
  Ferrum or a driver of their own
  ([#38](https://github.com/rubycdp/vessel/issues/38)).

* Ruby 3.1 and 3.2 support is dropped, Vessel requires Ruby 3.3 or newer, the
  same as Ferrum 1.0.

* Ferrum 1.0 is required. `js_errors` and `pending_connection_errors` are no
  longer Ferrum options and are dropped from the driver defaults.

### Changed

* Drivers are loaded when the crawler asks for them instead of when Vessel is
  required, and an unknown driver or a missing driver gem raises
  `Vessel::DriverNotFoundError` with the gem to install.
* Dependencies are up to date, Ferrum 1.0, Nokogiri 1.19, Addressable 2.10 and
  concurrent-ruby 1.3.

### Fixed

* `allow_cookies false` drops the cookies a page sets with the `:ferrum` driver
  too, every page is opened in a browser context of its own instead of sharing
  the default one where Chrome kept them.

## 0.3.0 (2026-08-27)

The first release since 2021, the internals were rewritten along the way.

### Breaking

* Middleware is a class with a `call(hash, fields)` method now and is declared by
  its name, `middleware "Debug", "Save"`. The `Middleware.build` chain of the
  previous release is gone.
* `timeout` and `ferrum` settings are replaced by `driver`, e.g.
  `driver :ferrum, timeout: 30`.
* `intercept` is replaced by `blacklist` and `whitelist`.
* Urls are visited only once by default, pass `once: false` to a request to
  visit one again.

### Added

* Pluggable drivers, `:ferrum` (default, real Chrome) and `:mechanize` (plain
  HTTP, no browser), plus a `Vessel::Driver` base class for your own.
* Fields api, `field :name, value: ...` with blocks, `service: true`, `rename:`
  and `Vessel::Cargo::FieldType` for per name normalization.
* Requests carry `data`, and accept per request `handler`, `headers`, `cookies`,
  `delay` and `once`.
* `start_urls` accepts a hash of `url => handler`.
* Cookies, `cookie`/`cookies` to set them and `allow_cookies` to control whether
  the ones a page sends back are kept for the next requests.
* Proxy rotation, `Vessel::RoundRobinProxy` and `Vessel::ShuffledProxy`.
* Retries of the requests that fail with a network error,
  `network_error_attempts`.
* Callbacks, `before_start`, `before`, `after_change`, `info`, `after`,
  `before_stop` and `on_error`.
* `Vessel.page_snapshot` to run the selectors against a Nokogiri document
  instead of the live page.
* CLI and a project skeleton, `vessel new`, `generate`, `list`, `settings`,
  `start`, `parse` and `version`.
* `Vessel::Cargo` is the crawler base class, `Vessel::Crawler` is kept as an
  alias.

### Fixed

* The stats timer task is shut down when a run finishes, it used to keep logging
  and hold a thread for the life of the process ([#36](https://github.com/rubycdp/vessel/issues/36)).
* An url is registered before its page is opened, threads racing for the same
  url no longer visit it in parallel.
* The skeleton of a new project is packaged completely, `vessel new` used to
  generate a project without `crawlers`, `log`, `config/fields` and
  `lib/helpers` when Vessel was installed as a gem
  ([#37](https://github.com/rubycdp/vessel/issues/37)).
* The middleware and the settings of a generated project, `Debug` took one
  argument where the pipeline passes two and the prod environment called
  `thread` instead of `threads`.
* The templator closes the file it writes a crawler to.
* Settings are deep cloned into the subclasses of a crawler.
* The engine is idle only when every scheduled request and item is done.
* Ferrum 0.15 and up with a proxy.

### Changed

* Minimum Ruby is 3.1, the same as Ferrum.
* Dependencies are up to date, Ferrum 0.18, Mechanize 2.14, Nokogiri 1.18 and
  Thor 1.5. Addressable, concurrent-ruby and logger are declared explicitly,
  they are required directly and used to come in through other gems. Logger is
  no longer a default gem on Ruby 4.0, without the dependency requiring Vessel
  raised a LoadError there.

## 0.2.0 (2021-03-09)

### Added

* `ferrum` setting to pass options to Ferrum
  ([#3](https://github.com/rubycdp/vessel/issues/3)).
* `start_urls` accepts an array.
* Data can be passed between callbacks.
* `intercept` to intercept traffic.
* `start_urls` is optional, the `parse` callback can schedule the first
  requests instead.
* `headers` setting in the crawler.
* `current_url`.
* Urls can be yielded either as `yield urls` or `yield *urls`.

### Fixed

* The thread pool is initialized when delegate methods are called.
* The scheduler is stopped when the work is finished.

### Changed

* Thor 1.0 runtime dependency
  ([#6](https://github.com/rubycdp/vessel/issues/6)).

## 0.1.1 (2020-04-06)

* Settings can be passed to the `run` method.
* `absolute_url` helper.
* Fix the case when multiple args are passed.
* Project skeleton.

## 0.1.0 (2019-09-17)

* Initial release.
