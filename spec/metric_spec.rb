# frozen_string_literal: true

require "spec_helper"
require "split/metric"

describe Split::Metric do
  describe "possible experiments" do
    it "should load the experiment if there is one, but no metric" do
      experiment = Split::ExperimentCatalog.find_or_create("color", "red", "blue")
      expect(Split::Metric.possible_experiments("color")).to eq([experiment])
    end

    it "should load the experiments in a metric" do
      experiment1 = Split::ExperimentCatalog.find_or_create("color", "red", "blue")
      experiment2 = Split::ExperimentCatalog.find_or_create("size", "big", "small")

      metric = Split::Metric.new(name: "purchase", experiments: [experiment1, experiment2])
      metric.save
      expect(Split::Metric.possible_experiments("purchase")).to include(experiment1, experiment2)
    end

    it "should load both the metric experiments and an experiment with the same name" do
      experiment1 = Split::ExperimentCatalog.find_or_create("purchase", "red", "blue")
      experiment2 = Split::ExperimentCatalog.find_or_create("size", "big", "small")

      metric = Split::Metric.new(name: "purchase", experiments: [experiment2])
      metric.save
      expect(Split::Metric.possible_experiments("purchase")).to include(experiment1, experiment2)
    end

    context "with a metric from the configuration" do
      let(:experiment) { Split::ExperimentCatalog.find("color") }

      before do
        Split.configuration.experiments = {
          color: { alternatives: ["red", "blue"], metric: :purchase }
        }
        Split::ExperimentCatalog.find_or_create("color")
      end

      it "should notice a winner chosen after a previous lookup" do
        expect { experiment.winner = "red" }
          .to change { Split::Metric.possible_experiments("purchase").first.has_winner? }.from(false).to(true)
      end

      it "should notice an experiment reopened after a previous lookup" do
        experiment.winner = "red"

        expect { experiment.reset_winner }
          .to change { Split::Metric.possible_experiments("purchase").first.has_winner? }.from(true).to(false)
      end

      it "should notice an experiment reset after a previous lookup" do
        expect { experiment.reset }
          .to change { Split::Metric.possible_experiments("purchase").first.key }.from("color").to("color:1")
      end
    end
  end
end
