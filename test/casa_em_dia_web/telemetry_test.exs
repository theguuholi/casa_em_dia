defmodule CasaEmDiaWeb.TelemetryTest do
  use ExUnit.Case, async: true

  test "metrics include HTTP, database and VM measurements with useful units" do
    metrics = CasaEmDiaWeb.Telemetry.metrics()

    assert Enum.any?(
             metrics,
             &(&1.name == [:phoenix, :endpoint, :stop, :duration] and &1.unit == :millisecond)
           )

    assert Enum.any?(metrics, &(&1.name == [:casa_em_dia, :repo, :query, :total_time]))
    assert Enum.any?(metrics, &(&1.name == [:vm, :memory, :total] and &1.unit == :kilobyte))
    assert Enum.any?(metrics, &(&1.tags == [:route]))
  end
end
