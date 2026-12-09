# frozen_string_literal: true

require "webrick"

class TestServer
  LAST_PAGE = 3
  SLOW_PAGE_DELAY = 0.5
  DROP_DELAY = 0.2

  attr_reader :port, :requested_paths

  def self.instance
    @instance ||= new.tap(&:start)
  end

  def start
    @requested_paths = Concurrent::Array.new
    @server = WEBrick::HTTPServer.new(BindAddress: "127.0.0.1", Port: 0,
                                      Logger: WEBrick::Log.new(File::NULL), AccessLog: [],
                                      RequestCallback: ->(r, _) { @requested_paths << r.path })
    @port = @server.config[:Port]
    @server.mount_proc("/pages") { |req, res| page(req, res) }
    @server.mount_proc("/slow") do |req, res|
      sleep(SLOW_PAGE_DELAY)
      page(req, res)
    end
    @server.mount_proc("/set") { |req, res| set_cookie(req, res) }
    @server.mount_proc("/image.png") { |_, r| image(r) }
    Thread.new { @server.start }
  end

  def url(path = "")
    "http://127.0.0.1:#{port}#{path}"
  end

  def dropping_url
    @dropping_url ||= begin
      socket = TCPServer.new("127.0.0.1", 0)
      Thread.new { loop { drop(socket.accept) } }
      "http://127.0.0.1:#{socket.addr[1]}/"
    end
  end

  private

  def page(req, res)
    number = req.path.split("/").last.to_i
    res["Content-Type"] = "text/html"
    res["Set-Cookie"] = "visited=#{number}; Path=/"
    res.body = <<~HTML
      <html>
        <head><title>Page #{number}</title></head>
        <body>
          <h1>Page #{number}</h1>
          <p id="header">#{req['X-Test']}</p>
          <p id="cookie">#{req['Cookie']}</p>
          <p id="script"></p>
          <img src="/image.png">
          #{%(<a class="next" href="/pages/#{number + 1}">Next</a>) if number < LAST_PAGE}
          <script>document.getElementById("script").textContent = "executed"</script>
        </body>
      </html>
    HTML
  end

  def set_cookie(req, res)
    name = req.path.split("/").last
    res["Content-Type"] = "text/html"
    res["Set-Cookie"] = "#{name}=1; Path=/"
    res.body = "<html><body><h1>Set #{name}</h1></body></html>"
  end

  def drop(connection)
    Thread.new do
      sleep(DROP_DELAY)
      connection.close
    end
  end

  def image(res)
    res["Content-Type"] = "image/png"
    res.body = "\x89PNG".b * 256
  end
end
