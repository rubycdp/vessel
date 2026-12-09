# frozen_string_literal: true

require "spec_helper"

describe Vessel::Scheduler do
  subject(:scheduler) { described_class.new(queue, settings) }

  let(:settings) { Vessel::Cargo.settings.merge(driver_name: :mechanize) }
  let(:queue)    { SizedQueue.new(1) }
  let(:request)  { Vessel::Request.new }

  describe "#post" do
    before { scheduler.post(request).each(&:wait) }

    it "pushes the response and the request to the queue" do
      expect(queue.pop).to eq([Vessel::Response.new(**request.to_handler), request])
    end

    it "counts the requests in the thread pool" do
      expect(scheduler.scheduled_task_count).to eq(1)
      expect(scheduler.completed_task_count).to eq(1)
    end
  end

  describe "#drain" do
    it "rejects the requests posted after it" do
      scheduler.drain
      scheduler.post(request).each(&:wait)

      expect(queue.pop.first.rejected).to be(true)
    end
  end

  describe "#stop" do
    let(:driver) { spy("driver") }
    let(:pool)   { spy("pool", wait_for_termination: true) }

    before do
      scheduler.instance_variable_set(:@driver, driver)
      scheduler.instance_variable_set(:@pool, pool)
    end

    it "shuts the thread pool down and stops the driver" do
      scheduler.stop

      expect(pool).to have_received(:shutdown)
      expect(pool).not_to have_received(:kill)
      expect(driver).to have_received(:stop)
    end

    it "kills the thread pool that doesn't finish in time" do
      allow(pool).to receive(:wait_for_termination).and_return(false)

      scheduler.stop

      expect(pool).to have_received(:kill)
    end
  end
end
