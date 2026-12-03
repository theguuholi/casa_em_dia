defmodule CasaEmDiaWeb.ProjectRoomLive.ComponentsTest do
  use CasaEmDiaWeb.ConnCase, async: true
  import Phoenix.LiveViewTest
  alias CasaEmDia.Programs.{Program, Room}
  alias CasaEmDiaWeb.ComponentHost
  alias CasaEmDiaWeb.ProjectRoomLive.Components

  setup do
    %{
      summary: %{built: "161.00", useful: "140.00", factor: "1.15"},
      typologies: [{"Térrea integrada", :integrated}, {"Sobrado", :two_storey}]
    }
  end

  describe "room_summary/1 — supplied areas and typology" do
    test "renders each total and the selected construction type", context do
      view =
        component(context.conn, :room_summary, %{
          form: program_form([]),
          summary: context.summary,
          typologies: context.typologies
        })

      assert has_element?(
               view,
               "section[aria-labelledby=area-title] #area-title",
               "Área construída estimada"
             )

      assert has_element?(view, "#built-area", "161.00")
      assert has_element?(view, "#useful-area", "140.00")
      assert has_element?(view, "p:has(#useful-area)", "1.15")
      assert has_element?(view, "label[for=program-typology]", "Tipo de construção")

      assert has_element?(
               view,
               "#program-typology option[value=integrated][selected]",
               "Térrea integrada"
             )

      assert has_element?(view, "#program-typology option[value=two_storey]", "Sobrado")
      assert has_element?(view, "details > summary", "Como a área é calculada")
      assert has_element?(view, "details > p", "Zero e campos vazios")
    end
  end

  describe "program_form/1 — room rows and presentation states" do
    test "renders each room field and shows the idle note only on the supplied room", context do
      rooms = [
        %Room{
          id: "11111111-1111-4111-8111-111111111111",
          name: "Sala",
          priority: :need,
          frequency: 7,
          area: Decimal.new(30)
        },
        %Room{
          id: "22222222-2222-4222-8222-222222222222",
          name: "Ateliê",
          priority: :wish,
          frequency: 1,
          area: Decimal.new(12)
        }
      ]

      view =
        component(context.conn, :program_form, %{
          form: program_form(rooms),
          summary: context.summary,
          typologies: context.typologies,
          status: "Salvo",
          can_undo?: false,
          idle_ids: [Enum.at(rooms, 1).id]
        })

      assert has_element?(view, "#program-form #save-status", "Salvo")

      for {room, index} <- Enum.with_index(rooms, 1) do
        prefix = "room-#{room.id}"

        assert has_element?(
                 view,
                 "#rooms-list > fieldset##{prefix} > legend",
                 "Ambiente #{index}"
               )

        assert has_element?(view, "input##{prefix}-name[value='#{room.name}'][maxlength='80']")

        assert has_element?(
                 view,
                 "select##{prefix}-priority option[value='#{room.priority}'][selected]"
               )

        assert has_element?(
                 view,
                 "input##{prefix}-frequency[value='#{room.frequency}'][min='0'][max='7'][step='1']"
               )

        assert has_element?(view, "input##{prefix}-area[value='#{room.area}'][inputmode=decimal]")

        for {field, label} <- [
              {"name", "Ambiente"},
              {"priority", "Prioridade"},
              {"frequency", "Dias por semana"},
              {"area", "Área útil"}
            ] do
          assert has_element?(view, "label[for='#{prefix}-#{field}']", label)
        end

        assert has_element?(
                 view,
                 "button#remove-room-#{room.id}[type=button][aria-label='Excluir ambiente #{index}']"
               )
      end

      assert has_element?(
               view,
               "#room-22222222-2222-4222-8222-222222222222 > p[role=note]",
               "Pouco uso previsto"
             )

      refute has_element?(view, "#room-11111111-1111-4111-8111-111111111111 > p[role=note]")
      refute has_element?(view, "#rooms-empty")
      refute has_element?(view, "#room-undo")
    end

    test "renders empty state, undo control and a supplied error", context do
      form =
        %Program{rooms: []}
        |> Ecto.Changeset.change()
        |> Ecto.Changeset.add_error(:typology, "selecione o tipo de construção")
        |> Map.put(:action, :validate)
        |> Phoenix.Component.to_form()

      view =
        component(context.conn, :program_form, %{
          form: form,
          summary: %{built: "0.00", useful: "0.00", factor: "1.15"},
          typologies: context.typologies,
          status: "Alterações não salvas",
          can_undo?: true,
          idle_ids: []
        })

      assert has_element?(view, "#rooms-empty > h2", "Quais ambientes")
      refute has_element?(view, "#rooms-list > fieldset")
      assert has_element?(view, "#room-undo #undo-remove[type=button]", "Desfazer")
      assert has_element?(view, "#program-form > p[role=alert]", "selecione o tipo de construção")
      assert has_element?(view, "#save-status", "Alterações não salvas")
      assert has_element?(view, "#built-area", "0.00")
    end
  end

  describe "add_room/1 — custom name and supplied suggestions" do
    test "renders name, suggestion list and add button without submitting", %{conn: conn} do
      form = Phoenix.Component.to_form(%{"name" => "Biblioteca"}, as: :room)
      view = component(conn, :add_room, %{form: form, suggestions: ["Sala", "Quarto"]})
      assert has_element?(view, "section[aria-labelledby=add-title] > h2", "Adicionar ambiente")
      assert has_element?(view, "#add-room-form label[for=new-room-name]", "Nome do ambiente")

      assert has_element?(
               view,
               "#new-room-name[value=Biblioteca][list=room-suggestions][required][maxlength='80']"
             )

      assert has_element?(view, "datalist#room-suggestions > option[value=Sala]")
      assert has_element?(view, "datalist#room-suggestions > option[value=Quarto]")
      refute has_element?(view, "datalist#room-suggestions > option:nth-child(3)")
      assert has_element?(view, "button#add-room[type=submit]", "Adicionar ambiente")
    end

    test "renders an empty suggestion list and name", %{conn: conn} do
      view =
        component(conn, :add_room, %{
          form: Phoenix.Component.to_form(%{"name" => ""}, as: :room),
          suggestions: []
        })

      assert has_element?(view, "#new-room-name[value='']")
      assert has_element?(view, "datalist#room-suggestions")
      refute has_element?(view, "#room-suggestions > option")
    end
  end

  defp program_form(rooms) do
    %Program{rooms: rooms} |> Ecto.Changeset.change() |> Phoenix.Component.to_form()
  end

  defp component(conn, name, props) do
    {:ok, view, _html} =
      live_isolated(conn, ComponentHost,
        session: %{"module" => Components, "component" => name, "props" => props}
      )

    view
  end
end
