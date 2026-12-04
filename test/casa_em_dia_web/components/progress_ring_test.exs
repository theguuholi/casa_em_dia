defmodule CasaEmDiaWeb.ProgressRingTest do
  use CasaEmDiaWeb.ConnCase, async: true
  import Phoenix.LiveViewTest

  describe "progress_ring/1 - parcial" do
    test "progresso parcial mostra contagem e descrição acessível", %{conn: conn} do
      view = ring(conn, %{count: 1, total: 4})

      assert has_element?(
               view,
               "#progress[role='img'][aria-label='1 de 4 itens concluídos: Entrega']"
             )

      assert has_element?(view, "#progress.h-16", "1/4")
      assert has_element?(view, "#progress-ring[stroke-dasharray='25.0 100']")
      refute has_element?(view, ".hero-check")
    end
  end

  describe "progress_ring/1 - conclusão" do
    test "concluído mostra check e aceita tamanho compacto e identificador próprio", %{conn: conn} do
      view = ring(conn, %{count: 4, total: 4, size: "compact", ring_id: "custom-ring"})
      assert has_element?(view, "#progress.h-9 .hero-check.h-4")
      assert has_element?(view, "#custom-ring[stroke-dasharray='100.0 100']")
      normal = ring(conn, %{count: 4, total: 4})
      assert has_element?(normal, "#progress .hero-check.h-6")
    end
  end

  describe "progress_ring/1 - limites" do
    test "total vazio permanece neutro e contagens ficam dentro dos limites", %{conn: conn} do
      empty = ring(conn, %{count: 2, total: 0})
      assert has_element?(empty, "#progress", "0/0")
      assert has_element?(empty, "#progress-ring[stroke-dasharray='0.0 100']")
      refute has_element?(empty, ".hero-check")
      negative = ring(conn, %{count: -1, total: 4})
      assert has_element?(negative, "#progress", "0/4")
      excess = ring(conn, %{count: 7, total: 4})
      assert has_element?(excess, "#progress[aria-label='4 de 4 itens concluídos: Entrega']")
    end
  end

  defp ring(conn, overrides) do
    props =
      Map.merge(
        %{id: "progress", count: 0, total: 4, label: "Entrega", size: "normal", ring_id: nil},
        overrides
      )

    {:ok, view, _} =
      live_isolated(conn, CasaEmDiaWeb.ComponentHost,
        session: %{
          "module" => CasaEmDiaWeb.DataComponents,
          "component" => :progress_ring,
          "props" => props
        }
      )

    view
  end
end
