---
sidebar_position: 12
---

# Logging

Vessel logs to `$stderr` at the info level, so `$stdout` is left to your items:

```shell
$ vessel start example.com > items.jsonl
```

Pass your own logger to log somewhere else or at another level:

```ruby
Vessel.logger = Logger.new("log/vessel.log", level: Logger::DEBUG)
```

Any object responding to `debug`, `info`, `warn` and `error` works. Use it from
your crawler or middleware as well:

```ruby
Vessel::Logger.info("Saved #{hash[:title]}")
```

At the debug level Vessel logs every scheduled request and every handler call,
at the info level the visited urls and the [stats](/docs/vessel/callbacks#stats)
every 4 seconds, at the error level network issues and errors raised in the
handlers and the middleware.

To see what the browser does pass `FERRUM_LOG=*` or a `logger` to the
[driver](/docs/vessel/drivers):

```ruby
class MyScraper < Vessel::Cargo
  driver :ferrum, logger: $stderr
end
```
