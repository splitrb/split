# frozen_string_literal: true

require "spec_helper"

describe Split::Algorithms::Whiplash do
  it "should return an algorithm" do
    experiment = Split::ExperimentCatalog.find_or_create("link_color", { "blue" => 1 }, { "red" => 1 })
    expect(Split::Algorithms::Whiplash.choose_alternative(experiment).class).to eq(Split::Alternative)
  end

  it "should return one of the results" do
    experiment = Split::ExperimentCatalog.find_or_create("link_color", { "blue" => 1 }, { "red" => 1 })
    expect(["red", "blue"]).to include Split::Algorithms::Whiplash.choose_alternative(experiment).name
  end

  it "should guess floats" do
    expect(Split::Algorithms::Whiplash.send(:arm_guess, 0, 0).class).to eq(Float)
    expect(Split::Algorithms::Whiplash.send(:arm_guess, 1, 0).class).to eq(Float)
    expect(Split::Algorithms::Whiplash.send(:arm_guess, 2, 1).class).to eq(Float)
    expect(Split::Algorithms::Whiplash.send(:arm_guess, 1000, 5).class).to eq(Float)
    expect(Split::Algorithms::Whiplash.send(:arm_guess, 10, -2).class).to eq(Float)
  end

  it "should count completions as successes and the other participants as failures" do
    # [participants, completions] => [completions + 7, participants - completions + 7]
    {
      [0, 0] => [7, 7],
      [1000, 0] => [7, 1007],
      [1000, 50] => [57, 957],
      [1000, 1400] => [1407, 7],
      [10, -2] => [7, 19]
    }.each do |(participants, completions), (successes, failures)|
      expect(Split::Algorithms).to receive(:beta_distribution_rng).with(successes, failures).and_return(0.5)
      Split::Algorithms::Whiplash.send(:arm_guess, participants, completions)
    end
  end

  it "should add up the completions of all goals" do
    experiment = Split::ExperimentCatalog.find_or_create({ "link_color" => ["signup", "purchase"] }, "blue", "red")
    experiment["blue"].participant_count = 1000
    experiment["blue"].set_completed_count(30, "signup")
    experiment["blue"].set_completed_count(20, "purchase")
    experiment["red"].participant_count = 1000
    experiment["red"].set_completed_count(60, "signup")
    experiment["red"].set_completed_count(40, "purchase")

    expect(Split::Algorithms).to receive(:beta_distribution_rng).with(57, 957).and_return(0.05)
    expect(Split::Algorithms).to receive(:beta_distribution_rng).with(107, 907).and_return(0.10)
    expect(Split::Algorithms::Whiplash.choose_alternative(experiment).name).to eq("red")
  end

  it "should almost always choose an alternative that is clearly better" do
    experiment = Split::ExperimentCatalog.find_or_create("link_color", "blue", "red")
    experiment.alternatives.each { |alternative| alternative.participant_count = 1000 }
    experiment["blue"].set_completed_count(50)
    experiment["red"].set_completed_count(100)

    # Each choice is "red" with a probability above 99.9%, so fewer than 190 of 200 is practically impossible.
    choices = Array.new(200) { Split::Algorithms::Whiplash.choose_alternative(experiment).name }
    expect(choices.count("red")).to be >= 190
  end
end
