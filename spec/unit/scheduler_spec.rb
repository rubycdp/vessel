# frozen_string_literal: true

require "spec_helper"

describe Vessel::Scheduler do
  let(:settings)  { Vessel::Cargo.settings.merge(driver_name: :mechanize) }
  let(:queue)     { SizedQueue.new(1) }
  let(:scheduler) { described_class.new(queue, settings) }
  let(:request)   { Vessel::Request.new }

  describe "#post" do
    it("pushes the response and the request to the queue") { expect(posted_results).to eq([response, request]) }
    it("counts the requests in the thread pool") { expect(task_counts_after_post).to eq([1, 1]) }

    def posted_results
      scheduler.post(request).each(&:wait)
      queue.pop
    end

    def task_counts_after_post
      scheduler.post(request).each(&:wait)
      [scheduler.scheduled_task_count, scheduler.completed_task_count]
    end

    def response = Vessel::Response.new(**request.to_handler)
  end

  describe "#drain" do
    it("rejects the requests posted after it") { expect(response_posted_after_drain.rejected).to be(true) }

    def response_posted_after_drain
      scheduler.drain
      scheduler.post(request).each(&:wait)
      queue.pop.first
    end
  end

  describe "#stop" do
    let(:driver) { spy("driver") }
    let(:pool)   { spy("pool", wait_for_termination: true) }

    before do
      scheduler.instance_variable_set(:@driver, driver)
      scheduler.instance_variable_set(:@pool, pool)
    end

    it("shuts the thread pool down") { expect(stopped(pool)).to have_received(:shutdown) }
    it("leaves the thread pool that finishes in time alone") { expect(stopped(pool)).not_to have_received(:kill) }
    it("kills the thread pool that doesn't finish in time") { expect(stopped(slow_pool)).to have_received(:kill) }
    it("stops the driver") { expect(stopped(driver)).to have_received(:stop) }

    def stopped(double)
      scheduler.stop
      double
    end

    def slow_pool
      allow(pool).to receive(:wait_for_termination).and_return(false)
      pool
    end
  end
end
