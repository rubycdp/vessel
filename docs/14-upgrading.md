---
sidebar_position: 14
---

# Upgrading to 1.0

This page lists every breaking change from 0.3 to 1.0. Nothing was deprecated
along the way, so no release warns you about what changed: check your crawlers
against the sections below. The full list for each release is in
[CHANGELOG.md](https://github.com/rubycdp/vessel/blob/main/CHANGELOG.md).

## Step by step

1. Use Ruby 3.3 or newer and add `gem "mechanize"` to your `Gemfile` if you use
   the `:mechanize` driver. See [Dependencies](#dependencies).
2. Update `vessel` to 1.0 and run `bundle update vessel ferrum`.
3. Read [Behavior changes](#behavior-changes). They're what most often surprises
   a crawler that ran fine on 0.3: logging, errors, and settings passed to `run`.
4. If you wrote a custom driver, check [Custom drivers](#custom-drivers).

## Dependencies

| Change | What to do | Since |
| --- | --- | --- |
| Ruby 3.1 and 3.2 are dropped | Use Ruby 3.3 or newer | 0.4 |
| Ferrum 1.0 is required | Drop `js_errors` and `pending_connection_errors` from the `driver :ferrum` options, Ferrum 1.0 removed them | 0.4 |
| Mechanize is no longer a dependency of Vessel | Add `gem "mechanize"` to your `Gemfile` to use the `:mechanize` driver | 0.4 |

A crawler that asks for a driver whose gem is missing, or for a driver that isn't
registered, raises `Vessel::DriverNotFoundError`, which names the gem to install.

## Removed APIs

| Removed | Use instead | Since |
| --- | --- | --- |
| `Cargo.store_cookies` | Nothing. It wrote cookies into the class settings. Cookies a page sets are kept for the run with [`allow_cookies`](/docs/vessel/headers-cookies#allow_cookiesvalue) | 0.5 |
| `Cargo.to_domain_name` | Nothing called it, set the name with [`domain`](/docs/vessel/settings#domainvalue) | 1.0 |
| `Driver::Page#full_response` | `status`, `headers` and `body` | 1.0 |

## Behavior changes

### Logging

Vessel used to log to `$stdout` at the debug level and set `$stdout.sync = true`
for the whole process. Since 0.5 it logs to `$stderr` at the info level and
leaves `$stdout` alone:

* A script that writes items to `$stdout` no longer gets log lines mixed in, so
  `ruby quotes.rb > quotes.json` works.
* For the debug lines, set the [`log_level`](/docs/vessel/settings#log_levelvalue)
  setting, the `VESSEL_LOG_LEVEL` environment variable or `--log-level` in the
  CLI.
* If you piped the log from `$stdout`, read it from `$stderr`, or set
  [`Vessel.logger=`](/docs/vessel/logging) to log somewhere else.
* If your script relied on `$stdout.sync` being on, set it yourself.

### Errors

In 0.3 the engine caught every error raised in a handler or by a failed request
and logged it, even when `on_error` raised. Since 0.5:

* An error raised in a handler is passed to
  [`on_error`](/docs/vessel/callbacks#on_errorrequest-error), the same as a
  request that keeps failing, and the rest of the pages are still crawled.
* The default `on_error` logs the error and the run goes on, as before.
* An error raised in `on_error` aborts the run: the pages that are loading are
  dropped, the run ends with the usual callbacks and `run` re-raises the error.
  If your `on_error` re-raised the error to have it logged, log it instead.
* Errors are counted in the new `errors` [stats](/docs/vessel/callbacks#stats)
  counter.

A failed request is retried in a new page. Vessel no longer restarts the browser,
which used to break the pages other threads were loading.

### Settings passed to `run`

`run(settings)` used to merge its settings into the crawler class for good, so
the next run of the same class started with them. Since 0.5 every run gets its
own copy of the settings and the class keeps what it declares. Pass the
settings to every `run` that needs them, or declare them on the class.

### Cookies

* The cookies a page sets are merged into the cookies of the run by name,
  domain and path. Each page used to replace all of them, so the cookies of the
  pages crawled before were lost. A failed request emptied them.
* A run no longer starts with the cookies the previous run received.
* With the `:ferrum` driver every page is opened in a browser context of its
  own. So `allow_cookies false` drops the cookies a page sets, which Chrome used
  to keep in the shared context.

### Callbacks and signals

* `info` and `before_stop` are called when the run ends. In 0.3 they ran when
  the process exited, and every run added another exit hook.
* `Ctrl+C` and `SIGTERM` stop a run gracefully: the pages that are loading are
  finished and the rest are skipped. A second `Ctrl+C` stops it at once. Vessel
  only sets these signal handlers during a run and puts yours back after it.
  In 0.3 it replaced the `SIGINT` handler for good.

## Custom drivers

The interface a custom driver implements is now
[documented](/docs/vessel/drivers#custom-driver) and typed in `sig/`. Two
details changed:

* `Vessel::Driver::Page#page` is declared on the base class and raises
  `NotImplementedError`. A page that doesn't define it fails when the response
  is built. The built-in pages always defined it, and the selectors already
  needed it.
* A failed page is closed and the url is retried with a new one from
  `create_page`. `restart` is no longer called on a network error.
