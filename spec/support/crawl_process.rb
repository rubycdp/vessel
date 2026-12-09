# frozen_string_literal: true

require "rbconfig"

class CrawlProcess
  TIMEOUT = 15

  attr_reader :lines

  def initialize(script, env = {})
    command = [RbConfig.ruby, "-rbundler/setup", "-I", File.join(PROJECT_ROOT, "lib"), script]
    @io = IO.popen(env, command, err: %i[child out])
    @lines = []
  end

  def signal(name)
    Process.kill(name, @io.pid)
  end

  def wait_for(text)
    deadline = now + TIMEOUT
    read_line(deadline) until lines.any? { |l| l.include?(text) }
  end

  def finish
    deadline = now + TIMEOUT
    nil while read_line(deadline)
    Process.wait2(@io.pid).last
  end

  def kill
    Process.kill("KILL", @io.pid)
    Process.wait(@io.pid)
  rescue Errno::ESRCH, Errno::ECHILD
    nil
  ensure
    @io.close
  end

  def items
    prefixed("item: ")
  end

  def callbacks
    prefixed("callback: ")
  end

  private

  def read_line(deadline)
    remaining = deadline - now
    readable = remaining.positive? && @io.wait_readable(remaining)
    raise "Timed out, the crawl printed:\n#{lines.join}" unless readable

    line = @io.gets
    lines << line if line
    line
  end

  def prefixed(prefix)
    lines.filter_map { |l| l.chomp.delete_prefix(prefix) if l.start_with?(prefix) }
  end

  def now
    Process.clock_gettime(Process::CLOCK_MONOTONIC)
  end
end
