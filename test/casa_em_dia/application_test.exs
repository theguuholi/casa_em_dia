defmodule CasaEmDia.ApplicationTest do
  use ExUnit.Case, async: false

  test "configuration changes preserve the running endpoint" do
    endpoint = Process.whereis(CasaEmDiaWeb.Endpoint)
    assert is_pid(endpoint)
    assert :ok = CasaEmDia.Application.config_change([], [], [])
    assert Process.whereis(CasaEmDiaWeb.Endpoint) == endpoint
    assert CasaEmDiaWeb.Endpoint.config(:server) == false
  end
end
