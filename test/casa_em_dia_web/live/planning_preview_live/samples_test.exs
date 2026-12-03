defmodule CasaEmDiaWeb.PlanningPreviewLive.SamplesTest do
  use ExUnit.Case, async: true
  alias CasaEmDiaWeb.PlanningPreviewLive.Samples

  test "redistribution preserves every cent and stage cost across all supported durations" do
    for duration <- 1..12 do
      timeline = Samples.timeline(~D[2028-02-29], duration)
      assert length(timeline.months) == 10 + duration
      assert Enum.sum(Enum.map(timeline.months, & &1.amount.amount)) == 57_483_893
      assert Enum.sum(Enum.map(timeline.stages, & &1.amount.amount)) == 57_483_893
      assert hd(timeline.stages).amount.amount == 3_449_034
      assert timeline.reserve.amount == 7_760_326
    end
  end
end
