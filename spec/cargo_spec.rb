# frozen_string_literal: true

require "spec_helper"
require "support/server"
require "support/crawl_process"
require "support/net_http_driver"

module Vessel
  describe Cargo do
    describe ".domain" do
      it("sets the domain of the crawler") { expect(crawler_of("example.com").new.domain).to eq("example.com") }
      it("registers the crawler under the domain") { expect(crawler_of("a.test")).to be(loader.find_crawler("a.test")) }

      def crawler_of(name) = Class.new(Cargo) { domain name }

      def loader = Vessel.loader
    end

    describe ".start_urls" do
      it "accepts string" do
        crawler = Class.new(Vessel::Cargo) { start_urls "blablabla" }

        expect(crawler.settings[:start_urls]).to eq("blablabla" => :parse)
      end

      it "accepts multiple strings" do
        crawler = Class.new(Vessel::Cargo) { start_urls "1", "2" }

        expect(crawler.settings[:start_urls]).to eq("1" => :parse, "2" => :parse)
      end

      it "accepts array" do
        crawler = Class.new(Vessel::Cargo) { start_urls %w[1 2] }

        expect(crawler.settings[:start_urls]).to eq("1" => :parse, "2" => :parse)
      end

      it "accepts hash" do
        crawler = Class.new(Vessel::Cargo) { start_urls "1" => :parse_one, "2" => :parse_two }

        expect(crawler.settings[:start_urls]).to eq("1" => :parse_one, "2" => :parse_two)
      end
    end

    describe ".settings" do
      it "copies settings to the subclasses" do
        parent = Class.new(Vessel::Cargo) do
          headers "Test" => "test"
          cookies [
            { name: "lang", value: "en", domain: "www.google.com", path: "/" }
          ]
        end
        child = Class.new(parent)

        expect(child.settings[:headers]).to eq(parent.settings[:headers])
        expect(child.settings[:headers]).not_to equal(parent.settings[:headers])

        expect(child.settings[:cookies]).to eq(parent.settings[:cookies])
        expect(child.settings[:cookies]).not_to equal(parent.settings[:cookies])
        expect(child.settings[:cookies][0]).not_to equal(parent.settings[:cookies][0])
      end
    end

    describe "#field" do
      after { Cargo::FieldType.types.delete(:price) }

      it("yields the fields as the item") { expect(item_of(title_field).first).to eq(title: "Page") }
      it("takes the value from the block") { expect(item_of(block_field).first).to eq(title: "Page") }
      it("keeps a service field out of the item") { expect(item_of(service_field).first).to eq({}) }
      it("passes a service field to the middleware") { expect(item_of(service_field).last.service).to eq(id: 1) }
      it("stores the field under its new name") { expect(item_of(renamed_field).first).to eq(writer: "Ann") }
      it("passes the value through its field type") { expect(item_of(price_field).first).to eq(price: 5.0) }
      it("skips the field type with typing false") { expect(item_of(untyped_price_field).first).to eq(price: "$5") }

      def item_of(declaration)
        Cargo::FieldType.add(:price) { |v| v.delete("$").to_f }
        items = []
        crawler = Class.new(Cargo) do
          driver :mechanize
          start_urls TestServer.instance.url("/pages/3")
          define_method(:parse) do |&yielder|
            instance_exec(&declaration)
            yielder.call(fields)
          end
        end
        crawler.run { |hash, fields| items.push(hash, fields) }
        items
      end

      def title_field = proc { field :title, value: "Page" }

      def block_field = proc { field(:title) { "Page" } }

      def service_field = proc { field :id, value: 1, service: true }

      def renamed_field = proc { field :author, value: "Ann", rename: { "author" => :writer } }

      def price_field = proc { field :price, value: "$5" }

      def untyped_price_field = proc { field :price, value: "$5", typing: false }
    end

    describe ".run" do
      let(:server) { TestServer.instance }
      let(:crawler) do
        Class.new(Cargo) do
          threads max: 1

          def parse
            yield({ title: at_css("h1").text, header: at_css("#header").text, cookie: at_css("#cookie").text,
                    script: at_css("#script").text, status: response.status, size: response.size,
                    cookies: response.cookies.map { |c| "#{c[:name]}=#{c[:value]}" } })

            link = at_css("a.next")
            yield request(url: absolute_url(link.attribute("href").to_s)) if link
          end
        end
      end

      after { @slow_crawl&.kill }

      it("runs with the settings passed to it on top of the class ones") { expect(runtime_settings_sent).to eq(sent) }
      it("leaves the class settings unchanged") { expect(class_headers_after_runtime_settings).to be_nil }
      it("starts every run without the cookies of the previous one") { expect(cookie_sent_on_second_run).to eq("") }

      it "runs to the end with an item block returning nil and calls the stop callbacks" do
        expect(slow_crawl.finish).to be_success
        expect(slow_crawl.items).to eq(["Page 1", "Page 2", "Page 3"])
        expect(slow_crawl.callbacks).to eq(%w[before_start after before_stop])
      end

      it "finishes the page in progress and skips the queued one on SIGINT" do
        expect(stop_slow_crawl("INT")).to be_success
        expect(slow_crawl.items).to eq(["Page 1", "Page 2"])
        expect(slow_crawl.callbacks).to eq(%w[before_start after before_stop])
      end

      it "finishes the page in progress and skips the queued one on SIGTERM" do
        expect(stop_slow_crawl("TERM")).to be_success
        expect(slow_crawl.items).to eq(["Page 1", "Page 2"])
        expect(slow_crawl.callbacks).to eq(%w[before_start after before_stop])
      end

      it "drops the page in progress on a second SIGINT" do
        expect(stop_slow_crawl("INT", "INT")).to be_success
        expect(slow_crawl.items).to eq(["Page 1"])
        expect(slow_crawl.callbacks).to eq(%w[before_start after before_stop])
      end

      it "restores the signal handlers it replaced" do
        slow_crawl.finish

        expect(slow_crawl.lines).to include("trap restored: true\n")
      end

      it("passes the error a handler raises to on_error") { expect(errors_on_broken_page).to eq(broken_page_errors) }
      it("crawls the other pages after a handler raises") { expect(titles_next_to_broken_page).to eq(["Page 3"]) }
      it("passes a request that keeps failing to on_error") { expect(urls_failed_on_closed_port).to match([local_url]) }
      it("logs the error with the default on_error") { expect(errors_logged_on_broken_page).to include(/broken page/) }
      it("calls the callbacks in order") { expect(callbacks_of_crawl).to eq(callbacks_in_order) }
      it("raises for an unknown driver") { expect { crawl_with_driver(:nope) }.to raise_error(missing) }
      it("passes every stats counter to the callbacks") { expect(stats_after_crawl.keys).to eq(stats_keys) }
      it("counts the errors in the stats") { expect(stats_after_broken_page).to include(errors: 1) }
      it("re-raises the error on_error raises") { expect { abort_on_broken_page }.to raise_error("broken page") }
      it("calls the stop callbacks when on_error raises") { expect(callbacks_on_abort).to eq(%i[after before_stop]) }
      it("logs at the level of the log_level setting") { expect(log_of_crawl(:debug)).to include(debug_line) }
      it("puts the log level back after the run") { expect(log_level_after_crawl(:debug)).to eq(::Logger::INFO) }
      it("prefers VESSEL_LOG_LEVEL to the log_level setting") { expect(log_of_crawl(:debug, "warn")).to be_empty }

      it("crawls with a custom driver") { expect(crawl_with_custom_driver).to match(every_page) }
      it("chains the middleware in order") { expect(middleware_calls.first.first).to include(tag: "pages") }
      it("passes the yielded item to every middleware") { expect(middleware_calls.first.last).not_to have_key(:tag) }
      it("counts the items a middleware rejects") { expect(stats_after_rejecting_items).to include(item_rejected: 1) }

      context "with the ferrum driver" do
        before { crawler.driver(:ferrum) }

        it("follows links and yields an item for every page") { expect(crawl).to match(every_page) }
        it("runs the scripts of a page") { expect(crawl.map { |i| i[:script] }).to all(eq("executed")) }
        it("sends the headers") { expect(crawl_with_header.map { |i| i[:header] }).to all(eq("vessel")) }
        it("sends the cookies from the settings") { expect(crawl_with_cookie.first[:cookie]).to eq("token=secret") }
        it("yields the cookies every page sets") { expect(crawl.map { |i| i[:cookies] }).to eq(cookies_set) }
        it("sends the cookies a page sets with the next requests") { expect(cookies_sent(crawl)).to eq(cookies_kept) }
        it("drops the cookies a page sets when they aren't allowed") { expect(cookies_sent_when_denied).to all(eq("")) }
        it("keeps the cookies of every page") { expect(cookies_sent_after_two_pages).to eq(%w[a=1 b=1]) }
        it("crawls through a proxy") { expect(crawl_through_proxy.map { |i| i[:title] }).to eq(titles) }
        it("retries a request that fails with a network error") { expect(attempts_on_network_error).to eq([1, 2]) }
        it("loads the other pages while retrying a network error") { expect(titles_next_to_dropped_page).to eq(titles) }
        it("loads the images of a page") { expect(paths_requested_by_crawl).to include("/image.png") }
        it("skips blacklisted resources") { expect(paths_requested_with_blacklist).not_to include("/image.png") }
      end

      context "with the mechanize driver" do
        before { crawler.driver(:mechanize) }

        it("follows links and yields an item for every page") { expect(crawl).to match(every_page) }
        it("leaves the scripts of a page alone") { expect(crawl.map { |i| i[:script] }).to all(eq("")) }
        it("sends the headers") { expect(crawl_with_header.map { |i| i[:header] }).to all(eq("vessel")) }
        it("sends the cookies from the settings") { expect(crawl_with_cookie.first[:cookie]).to eq("token=secret") }
        it("yields the cookies every page sets") { expect(crawl.map { |i| i[:cookies] }).to eq(cookies_set) }
        it("sends the cookies a page sets with the next requests") { expect(cookies_sent(crawl)).to eq(cookies_kept) }
        it("drops the cookies a page sets when they aren't allowed") { expect(cookies_sent_when_denied).to all(eq("")) }
        it("keeps the cookies of every page") { expect(cookies_sent_after_two_pages).to eq(%w[a=1 b=1]) }
        it("crawls through a proxy") { expect(crawl_through_proxy.map { |i| i[:title] }).to eq(titles) }
        it("retries a request that fails with a network error") { expect(attempts_on_network_error).to eq([1, 2]) }
      end

      def slow_crawl
        @slow_crawl ||= CrawlProcess.new(File.join(PROJECT_ROOT, "spec/fixtures/slow_pages_crawler.rb"),
                                         "TEST_SERVER_URL" => server.url)
      end

      def stop_slow_crawl(*signals)
        slow_crawl.wait_for("item: Page 1")
        slow_crawl.signal(signals.first)
        signals.drop(1).each do |s|
          slow_crawl.wait_for("Engine: stopping")
          slow_crawl.signal(s)
        end
        slow_crawl.finish
      end

      def crawl(*urls, **settings)
        items = []
        server.requested_paths.clear
        crawler.start_urls(*(urls.empty? ? server.url("/pages/1") : urls))
        crawler.run(settings) { |i| items << i }
        items.sort_by { |i| i[:title] }
      end

      def crawl_with_custom_driver
        crawler.driver(:net_http)
        crawl
      end

      def middleware_calls
        calls = []
        stub_const("TagItem", Class.new(Middleware) { def call(hash, _) = hash.merge(tag: settings[:domain]) })
        stub_const("RecordItem", Class.new(Middleware) do
          define_method(:call) do |hash, fields|
            calls << [hash, fields.to_h]
            hash
          end
        end)
        crawler.domain("pages")
        crawler.middleware("TagItem", "RecordItem")
        crawl_page_without_block
        calls
      end

      def stats_after_rejecting_items
        stats = {}
        stub_const("RejectItem", Class.new(Middleware) { def call(*) = raise(Middleware::InvalidItemError) })
        crawler.middleware("RejectItem")
        crawler.define_method(:after) { |s| stats.merge!(s) }
        crawl_page_without_block
        stats
      end

      def crawl_page_without_block
        crawler.driver(:mechanize)
        crawler.start_urls(server.url("/pages/3"))
        crawler.run
      end

      def runtime_settings_sent
        crawler.driver(:mechanize)
        crawler.cookie(name: "token", value: "secret", domain: "127.0.0.1", path: "/")
        item = crawl(headers: { "X-Test" => "runtime" }).first
        item.values_at(:header, :cookie)
      end

      def class_headers_after_runtime_settings
        crawler.driver(:mechanize)
        crawl(headers: { "X-Test" => "runtime" })
        crawler.settings[:headers]
      end

      def cookie_sent_on_second_run
        crawler.driver(:mechanize)
        crawl
        crawl.first[:cookie]
      end

      def sent
        %w[runtime token=secret]
      end

      def crawl_with_header
        crawler.headers("X-Test" => "vessel")
        crawl
      end

      def crawl_with_cookie
        crawler.cookie(name: "token", value: "secret", domain: "127.0.0.1", path: "/")
        crawl
      end

      def cookies_sent_when_denied
        crawler.allow_cookies(false)
        cookies_sent(crawl)
      end

      def cookies_sent_after_two_pages
        crawler.prepend(Module.new do
          def parse
            return yield(request(url: "/pages/3")) if url.path == "/set/b"

            super if url.path == "/pages/3"
          end
        end)
        crawl(server.url("/set/a"), server.url("/set/b")).first[:cookie].split("; ").sort
      end

      def crawl_through_proxy
        proxy = Class.new(RoundRobinProxy)
        proxy.const_set(:PROXIES, [{ host: "127.0.0.1", port: server.port }].freeze)
        crawler.proxy(proxy)
        crawl("http://vessel.test/pages/1")
      end

      def paths_requested_with_blacklist
        crawler.blacklist([/image\.png/])
        paths_requested_by_crawl
      end

      def attempts_on_network_error
        url = "http://127.0.0.1:#{closed_port}/"
        errors = []
        allow(Logger.instance).to receive(:error) { |m| errors << m }
        crawler.network_error_attempts(2)
        crawl(url)
        errors.filter_map { |e| e[/\ADriver: network issue for #{Regexp.escape(url)}, attempt #(\d+)\z/, 1]&.to_i }
      end

      def errors_on_broken_page
        errors = record_errors
        crawl_broken_page
        errors.map { |u, e| [u, e.message] }
      end

      def titles_next_to_broken_page
        record_errors
        crawl_broken_page.map { |i| i[:title] }
      end

      def urls_failed_on_closed_port
        errors = record_errors
        silence_errors
        crawler.network_error_attempts(1)
        crawl("http://127.0.0.1:#{closed_port}/")
        errors.map(&:first)
      end

      def errors_logged_on_broken_page
        logged = []
        allow(Logger.instance).to receive(:error) { |m| logged << m }
        crawl_broken_page
        logged
      end

      def callbacks_of_crawl
        called = []
        callbacks_in_order.uniq.each { |c| crawler.define_method(c) { |*| called << c } }
        crawler.driver(:mechanize)
        crawl
        called
      end

      def callbacks_in_order = %i[before_start before after info before_stop]

      def crawl_with_driver(name)
        crawler.driver(name)
        crawl
      end

      def missing = DriverNotFoundError

      def stats_after_crawl
        stats = {}
        crawler.driver(:mechanize)
        crawler.define_method(:after) { |s| stats.merge!(s) }
        crawl
        stats
      end

      def stats_keys
        %i[req_enqueued res_dequeued res_handled item_pipelined item_processed item_sent item_rejected errors idling]
      end

      def stats_after_broken_page
        stats = {}
        crawler.define_method(:after) { |s| stats.merge!(s) }
        silence_errors
        crawl_broken_page
        stats
      end

      def abort_on_broken_page
        crawler.define_method(:on_error) { |_, e| raise e }
        silence_errors
        crawl_broken_page
      end

      def callbacks_on_abort
        called = []
        crawler.define_method(:after) { |_| called << :after }
        crawler.define_method(:before_stop) { called << :before_stop }
        abort_on_broken_page
      rescue RuntimeError
        called
      end

      def crawl_broken_page
        crawler.prepend(Module.new do
          def parse
            raise "broken page" if at_css("h1").text == "Page 2"

            super
          end
        end)
        crawl(server.url("/pages/2"), server.url("/pages/3"))
      end

      def record_errors
        errors = []
        crawler.define_method(:on_error) { |r, e| errors << [r.url.to_s, e] }
        errors
      end

      def silence_errors
        allow(Logger.instance).to receive(:error)
      end

      def broken_page_errors
        [[server.url("/pages/2"), "broken page"]]
      end

      def local_url
        %r{\Ahttp://127\.0\.0\.1:\d+/\z}
      end

      def titles_next_to_dropped_page
        crawler.threads(max: 2)
        crawler.network_error_attempts(2)
        silence_errors
        crawl(server.dropping_url, server.url("/slow/1")).map { |i| i[:title] }
      end

      def log_of_crawl(level, env_level = nil)
        crawler.log_level(level)
        crawler.driver(:mechanize)
        ENV["VESSEL_LOG_LEVEL"] = env_level
        with_own_logger { |io| crawl && io.string }
      ensure
        ENV.delete("VESSEL_LOG_LEVEL")
      end

      def log_level_after_crawl(level)
        crawler.log_level(level)
        crawler.driver(:mechanize)
        with_own_logger { crawl && Vessel.logger.level }
      end

      def with_own_logger
        io = StringIO.new
        previous = Vessel.logger
        Vessel.logger = ::Logger.new(io, level: :info)
        yield io
      ensure
        Vessel.logger = previous
      end

      def debug_line
        "Engine: crawler starts processing"
      end

      def paths_requested_by_crawl
        crawl
        server.requested_paths.dup
      end

      def cookies_sent(items)
        items.map { |i| i[:cookie] }
      end

      def titles
        ["Page 1", "Page 2", "Page 3"]
      end

      def every_page
        titles.map { |t| a_hash_including(title: t, status: 200, size: be_positive) }
      end

      def cookies_set
        [["visited=1"], ["visited=2"], ["visited=3"]]
      end

      def cookies_kept
        ["", "visited=1", "visited=2"]
      end

      def closed_port
        socket = TCPServer.new("127.0.0.1", 0)
        socket.addr[1]
      ensure
        socket.close
      end
    end
  end
end
