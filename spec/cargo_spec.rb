# frozen_string_literal: true

require "spec_helper"
require "support/server"
require "support/crawl_process"
require "support/net_http_driver"

module Vessel
  describe Cargo do
    describe ".domain" do
      let!(:crawler) { Class.new(Cargo) { domain "a.test" } }

      it "sets the domain of the crawler" do
        expect(crawler.new.domain).to eq("a.test")
      end

      it "registers the crawler under the domain" do
        expect(Vessel.loader.find_crawler("a.test")).to be(crawler)
      end
    end

    describe ".start_urls" do
      let(:crawler) { Class.new(Cargo) }

      it "takes a url" do
        crawler.start_urls "https://example.com"

        expect(crawler.settings[:start_urls]).to eq("https://example.com" => :parse)
      end

      it "takes many urls" do
        crawler.start_urls "1", "2"

        expect(crawler.settings[:start_urls]).to eq("1" => :parse, "2" => :parse)
      end

      it "takes an array of urls" do
        crawler.start_urls %w[1 2]

        expect(crawler.settings[:start_urls]).to eq("1" => :parse, "2" => :parse)
      end

      it "takes a hash of urls and their handlers" do
        crawler.start_urls "1" => :parse_one, "2" => :parse_two

        expect(crawler.settings[:start_urls]).to eq("1" => :parse_one, "2" => :parse_two)
      end
    end

    describe ".settings" do
      let(:parent) do
        Class.new(Cargo) do
          headers "Test" => "test"
          cookies [{ name: "lang", value: "en", domain: "www.google.com", path: "/" }]
        end
      end
      let(:child) { Class.new(parent) }

      it "copies the headers to the subclasses" do
        expect(child.settings[:headers]).to eq(parent.settings[:headers])
        expect(child.settings[:headers]).not_to equal(parent.settings[:headers])
      end

      it "copies the cookies to the subclasses" do
        expect(child.settings[:cookies]).to eq(parent.settings[:cookies])
        expect(child.settings[:cookies]).not_to equal(parent.settings[:cookies])
        expect(child.settings[:cookies][0]).not_to equal(parent.settings[:cookies][0])
      end
    end

    describe "#field" do
      let(:items) { [] }
      let(:crawler) do
        Class.new(Cargo) do
          driver :mechanize
          start_urls TestServer.instance.url("/pages/3")
        end
      end

      before { Cargo::FieldType.add(:price) { |v| v.delete("$").to_f } }

      after { Cargo::FieldType.types.delete(:price) }

      it "yields the fields as the item" do
        crawler.class_eval do
          def parse
            field :title, value: "Page"
            yield fields
          end
        end

        crawler.run { |i| items << i }

        expect(items).to eq([{ title: "Page" }])
      end

      it "takes the value from the block" do
        crawler.class_eval do
          def parse
            field(:title) { at_css("h1").text }
            yield fields
          end
        end

        crawler.run { |i| items << i }

        expect(items).to eq([{ title: "Page 3" }])
      end

      it "keeps a service field out of the item and passes it to the middleware" do
        crawler.class_eval do
          def parse
            field :id, value: 1, service: true
            yield fields
          end
        end

        crawler.run { |hash, fields| items.push(hash, fields.service) }

        expect(items).to eq([{}, { id: 1 }])
      end

      it "stores the field under its new name" do
        crawler.class_eval do
          def parse
            field :author, value: "Ann", rename: { "author" => :writer }
            yield fields
          end
        end

        crawler.run { |i| items << i }

        expect(items).to eq([{ writer: "Ann" }])
      end

      it "passes the value through its field type" do
        crawler.class_eval do
          def parse
            field :price, value: "$5"
            yield fields
          end
        end

        crawler.run { |i| items << i }

        expect(items).to eq([{ price: 5.0 }])
      end

      it "skips the field type when typing is off" do
        crawler.class_eval do
          def parse
            field :price, value: "$5", typing: false
            yield fields
          end
        end

        crawler.run { |i| items << i }

        expect(items).to eq([{ price: "$5" }])
      end
    end

    describe ".run" do
      let(:server) { TestServer.instance }
      let(:titles) { ["Page 1", "Page 2", "Page 3"] }
      let(:every_page) { titles.map { |t| a_hash_including(title: t, status: 200, size: be_positive) } }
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

      let(:broken_second_page) do
        Module.new do
          define_method(:parse) do |&block|
            raise "broken page" if at_css("h1").text == "Page 2"

            super(&block)
          end
        end
      end
      let(:page_after_two_cookies) do
        Module.new do
          define_method(:parse) do |&block|
            return block.call(request(url: "/pages/3")) if url.path == "/set/b"

            super(&block) if url.path == "/pages/3"
          end
        end
      end

      def crawl(*urls, **settings)
        items = []
        server.requested_paths.clear
        crawler.start_urls(*(urls.empty? ? server.url("/pages/1") : urls))
        crawler.run(settings) { |i| items << i }
        items.sort_by { |i| i[:title] }
      end

      def closed_port
        socket = TCPServer.new("127.0.0.1", 0)
        socket.addr[1]
      ensure
        socket.close
      end

      it "runs with the settings passed to it on top of the class ones" do
        crawler.driver(:mechanize)
        crawler.cookie(name: "token", value: "secret", domain: "127.0.0.1", path: "/")

        item = crawl(headers: { "X-Test" => "runtime" }).first

        expect(item.values_at(:header, :cookie)).to eq(%w[runtime token=secret])
      end

      it "leaves the class settings unchanged" do
        crawler.driver(:mechanize)

        crawl(headers: { "X-Test" => "runtime" })

        expect(crawler.settings[:headers]).to be_nil
      end

      it "starts every run without the cookies of the previous one" do
        crawler.driver(:mechanize)
        crawl

        expect(crawl.first[:cookie]).to eq("")
      end

      it "calls the callbacks in order" do
        called = []
        %i[before_start before after info before_stop].each { |c| crawler.define_method(c) { |*| called << c } }
        crawler.driver(:mechanize)

        crawl

        expect(called).to eq(%i[before_start before after info before_stop])
      end

      it "passes every stats counter to the callbacks" do
        stats = {}
        crawler.define_method(:after) { |s| stats.merge!(s) }
        crawler.driver(:mechanize)

        crawl

        expect(stats.keys).to eq(%i[req_enqueued res_dequeued res_handled item_pipelined item_processed
                                    item_sent item_rejected errors idling])
      end

      it "raises for an unknown driver" do
        crawler.driver(:nope)

        expect { crawl }.to raise_error(DriverNotFoundError)
      end

      it "passes a request that keeps failing to on_error" do
        failed = []
        crawler.define_method(:on_error) { |r, _| failed << r.url.to_s }
        crawler.network_error_attempts(1)
        allow(Logger.instance).to receive(:error)

        crawl("http://127.0.0.1:#{closed_port}/")

        expect(failed).to match([%r{\Ahttp://127\.0\.0\.1:\d+/\z}])
      end

      it "crawls with a custom driver" do
        crawler.driver(:net_http)

        expect(crawl).to match(every_page)
      end

      it "chains the middleware in order and passes the yielded item to every one" do
        calls = []
        stub_const("TagItem", Class.new(Middleware) { def call(hash, _) = hash.merge(tag: settings[:domain]) })
        stub_const("RecordItem", Class.new(Middleware) do
          define_method(:call) do |hash, fields|
            calls << [hash, fields.to_h]
            hash
          end
        end)
        crawler.driver(:mechanize)
        crawler.domain("pages")
        crawler.middleware("TagItem", "RecordItem")
        crawler.start_urls(server.url("/pages/3"))

        crawler.run

        expect(calls.first.first).to include(title: "Page 3", tag: "pages")
        expect(calls.first.last).not_to have_key(:tag)
      end

      it "counts the items a middleware rejects" do
        stats = {}
        stub_const("RejectItem", Class.new(Middleware) { def call(*) = raise(Middleware::InvalidItemError) })
        crawler.define_method(:after) { |s| stats.merge!(s) }
        crawler.driver(:mechanize)
        crawler.middleware("RejectItem")
        crawler.start_urls(server.url("/pages/3"))

        crawler.run

        expect(stats).to include(item_rejected: 1)
      end

      context "when a handler raises" do
        before do
          crawler.prepend(broken_second_page)
        end

        it "passes the error to on_error" do
          errors = []
          crawler.define_method(:on_error) { |r, e| errors << [r.url.to_s, e.message] }

          crawl(server.url("/pages/2"), server.url("/pages/3"))

          expect(errors).to eq([[server.url("/pages/2"), "broken page"]])
        end

        it "crawls the other pages" do
          crawler.define_method(:on_error) { |*| nil }

          items = crawl(server.url("/pages/2"), server.url("/pages/3"))

          expect(items.map { |i| i[:title] }).to eq(["Page 3"])
        end

        it "logs the error with the default on_error" do
          errors = []
          allow(Logger.instance).to receive(:error) { |m| errors << m }

          crawl(server.url("/pages/2"), server.url("/pages/3"))

          expect(errors).to include(/broken page/)
        end

        it "counts the error in the stats" do
          stats = {}
          crawler.define_method(:after) { |s| stats.merge!(s) }
          allow(Logger.instance).to receive(:error)

          crawl(server.url("/pages/2"), server.url("/pages/3"))

          expect(stats).to include(errors: 1)
        end
      end

      context "when on_error raises" do
        before do
          crawler.prepend(broken_second_page)
          crawler.define_method(:on_error) { |_, e| raise e }
          allow(Logger.instance).to receive(:error)
        end

        it "re-raises the error" do
          expect { crawl(server.url("/pages/2"), server.url("/pages/3")) }.to raise_error("broken page")
        end

        it "calls the stop callbacks" do
          called = []
          crawler.define_method(:after) { |_| called << :after }
          crawler.define_method(:before_stop) { called << :before_stop }

          expect { crawl(server.url("/pages/2"), server.url("/pages/3")) }.to raise_error("broken page")
          expect(called).to eq(%i[after before_stop])
        end
      end

      context "with a logger of its own" do
        let(:log) { StringIO.new }
        let!(:default_logger) { Vessel.logger }

        before do
          Vessel.logger = ::Logger.new(log, level: :info)
          crawler.driver(:mechanize)
          crawler.log_level(:debug)
        end

        after do
          Vessel.logger = default_logger
          ENV.delete("VESSEL_LOG_LEVEL")
        end

        it "logs at the level of the log_level setting" do
          crawl

          expect(log.string).to include("Engine: crawler starts processing")
        end

        it "puts the log level back after the run" do
          crawl

          expect(Vessel.logger.level).to eq(::Logger::INFO)
        end

        it "prefers VESSEL_LOG_LEVEL to the log_level setting" do
          ENV["VESSEL_LOG_LEVEL"] = "warn"

          crawl

          expect(log.string).to be_empty
        end
      end

      context "with a crawl in a process of its own" do
        let(:slow_crawl) do
          CrawlProcess.new(File.join(PROJECT_ROOT, "spec/fixtures/slow_pages_crawler.rb"),
                           "TEST_SERVER_URL" => server.url)
        end

        after { slow_crawl.kill }

        def stop_slow_crawl(*signals)
          slow_crawl.wait_for("item: Page 1")
          slow_crawl.signal(signals.first)
          signals.drop(1).each do |s|
            slow_crawl.wait_for("Engine: stopping")
            slow_crawl.signal(s)
          end
          slow_crawl.finish
        end

        it "runs to the end with an item block returning nil and calls the stop callbacks" do
          expect(slow_crawl.finish).to be_success
          expect(slow_crawl.items).to eq(titles)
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
      end

      context "with the ferrum driver" do
        before { crawler.driver(:ferrum) }

        it "follows links and yields an item for every page" do
          expect(crawl).to match(every_page)
        end

        it "runs the scripts of a page" do
          expect(crawl.map { |i| i[:script] }).to all(eq("executed"))
        end

        it "sends the headers" do
          crawler.headers("X-Test" => "vessel")

          expect(crawl.map { |i| i[:header] }).to all(eq("vessel"))
        end

        it "sends the cookies from the settings" do
          crawler.cookie(name: "token", value: "secret", domain: "127.0.0.1", path: "/")

          expect(crawl.first[:cookie]).to eq("token=secret")
        end

        it "yields the cookies every page sets" do
          expect(crawl.map { |i| i[:cookies] }).to eq([["visited=1"], ["visited=2"], ["visited=3"]])
        end

        it "sends the cookies a page sets with the next requests" do
          expect(crawl.map { |i| i[:cookie] }).to eq(["", "visited=1", "visited=2"])
        end

        it "drops the cookies a page sets when they aren't allowed" do
          crawler.allow_cookies(false)

          expect(crawl.map { |i| i[:cookie] }).to all(eq(""))
        end

        it "keeps the cookies of every page" do
          crawler.prepend(page_after_two_cookies)

          items = crawl(server.url("/set/a"), server.url("/set/b"))

          expect(items.first[:cookie].split("; ").sort).to eq(%w[a=1 b=1])
        end

        it "crawls through a proxy" do
          proxy = Class.new(RoundRobinProxy)
          proxy.const_set(:PROXIES, [{ host: "127.0.0.1", port: server.port }].freeze)
          crawler.proxy(proxy)

          expect(crawl("http://vessel.test/pages/1").map { |i| i[:title] }).to eq(titles)
        end

        it "retries a request that fails with a network error" do
          url = "http://127.0.0.1:#{closed_port}/"
          errors = []
          allow(Logger.instance).to receive(:error) { |m| errors << m }
          crawler.network_error_attempts(2)

          crawl(url)

          expect(errors.grep(/\ADriver: network issue for #{Regexp.escape(url)}/).size).to eq(2)
        end

        it "loads the other pages while retrying a network error" do
          crawler.threads(max: 2)
          crawler.network_error_attempts(2)
          allow(Logger.instance).to receive(:error)

          items = crawl(server.dropping_url, server.url("/slow/1"))

          expect(items.map { |i| i[:title] }).to eq(titles)
        end

        it "loads the images of a page" do
          crawl

          expect(server.requested_paths).to include("/image.png")
        end

        it "skips blacklisted resources" do
          crawler.blacklist([/image\.png/])

          crawl

          expect(server.requested_paths).not_to include("/image.png")
        end
      end

      context "with the mechanize driver" do
        before { crawler.driver(:mechanize) }

        it "follows links and yields an item for every page" do
          expect(crawl).to match(every_page)
        end

        it "leaves the scripts of a page alone" do
          expect(crawl.map { |i| i[:script] }).to all(eq(""))
        end

        it "sends the headers" do
          crawler.headers("X-Test" => "vessel")

          expect(crawl.map { |i| i[:header] }).to all(eq("vessel"))
        end

        it "sends the cookies from the settings" do
          crawler.cookie(name: "token", value: "secret", domain: "127.0.0.1", path: "/")

          expect(crawl.first[:cookie]).to eq("token=secret")
        end

        it "yields the cookies every page sets" do
          expect(crawl.map { |i| i[:cookies] }).to eq([["visited=1"], ["visited=2"], ["visited=3"]])
        end

        it "sends the cookies a page sets with the next requests" do
          expect(crawl.map { |i| i[:cookie] }).to eq(["", "visited=1", "visited=2"])
        end

        it "drops the cookies a page sets when they aren't allowed" do
          crawler.allow_cookies(false)

          expect(crawl.map { |i| i[:cookie] }).to all(eq(""))
        end

        it "keeps the cookies of every page" do
          crawler.prepend(page_after_two_cookies)

          items = crawl(server.url("/set/a"), server.url("/set/b"))

          expect(items.first[:cookie].split("; ").sort).to eq(%w[a=1 b=1])
        end

        it "crawls through a proxy" do
          proxy = Class.new(RoundRobinProxy)
          proxy.const_set(:PROXIES, [{ host: "127.0.0.1", port: server.port }].freeze)
          crawler.proxy(proxy)

          expect(crawl("http://vessel.test/pages/1").map { |i| i[:title] }).to eq(titles)
        end

        it "retries a request that fails with a network error" do
          url = "http://127.0.0.1:#{closed_port}/"
          errors = []
          allow(Logger.instance).to receive(:error) { |m| errors << m }
          crawler.network_error_attempts(2)

          crawl(url)

          expect(errors.grep(/\ADriver: network issue for #{Regexp.escape(url)}/).size).to eq(2)
        end
      end
    end
  end
end
