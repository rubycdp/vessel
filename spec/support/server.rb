# frozen_string_literal: true

require "webrick"

class TestServer
  LAST_PAGE = 3

  attr_reader :port

  def self.instance
    @instance ||= new.tap(&:start)
  end

  def start
    @server = WEBrick::HTTPServer.new(BindAddress: "127.0.0.1", Port: 0,
                                      Logger: WEBrick::Log.new(File::NULL), AccessLog: [])
    @port = @server.config[:Port]
    @server.mount_proc("/pages") { |req, res| page(req, res) }
    @server.mount_proc("/image.png") { |_, res| image(res) }
    @thread = Thread.new { @server.start }
  end

  def url(path = "")
    "http://127.0.0.1:#{port}#{path}"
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

  def image(res)
    res["Content-Type"] = "image/png"
    res.body = "\x89PNG".b * 256
  end
end
