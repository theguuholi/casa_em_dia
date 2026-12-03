defmodule CasaEmDiaWeb.PlanningPreviewLive.SamplesTest do
  use ExUnit.Case, async: true
  alias CasaEmDiaWeb.PlanningPreviewLive.Samples

  test "overlapping phases preserve every cent without duplicating costs in stage details" do
    timeline = Samples.timeline(~D[2028-02-29])
    assert length(timeline.months) == 12
    assert Enum.sum(Enum.map(timeline.months, & &1.amount.amount)) == 57_483_893
    assert Enum.sum(Enum.map(timeline.stages, & &1.amount.amount)) == 57_483_893
    assert Enum.sum(Enum.map(timeline.stage_months, & &1.amount.amount)) == 3_449_034
    assert hd(timeline.stages).duration == 4
    assert Enum.at(timeline.stages, 5).duration == 4
    assert Enum.at(timeline.stages, 6).duration == 2
    assert Enum.at(timeline.months, 7).amount.amount == 7_185_487
    assert Enum.at(timeline.months, 10).amount.amount == 5_173_550
    assert Enum.at(timeline.months, 11).amount.amount == 1_149_678
    assert timeline.reserve.amount == 7_760_326
    assert Enum.at(timeline.months, 2).amount.amount == 6_610_647
    assert Enum.at(timeline.stage_months, 2).amount.amount == 862_258
  end
end
