defmodule CasaEmDia.Planning.Template do
  @moduledoc "Initial twelve-month model approved in the preview, including parallel fronts. Dates and unchecked tasks are proposals, not reported execution."
  @stages [
    {"Projetos e aprovações", 0, 4,
     [
       "Levantamentos e programa definidos",
       "Projeto arquitetônico executivo detalhado",
       "Projetos complementares compatibilizados",
       "Aprovações necessárias obtidas"
     ]},
    {"Fundação e infraestrutura", 2, 1,
     ["Locação conferida", "Fundação executada", "Infraestrutura conferida"]},
    {"Estrutura, alvenaria e cobertura", 3, 3,
     ["Estrutura conferida", "Alvenaria concluída", "Cobertura concluída"]},
    {"Instalações", 5, 2,
     [
       "Instalações elétricas conferidas",
       "Instalações hidráulicas conferidas",
       "Testes realizados"
     ]},
    {"Reboco, contrapiso e impermeabilização", 6, 2,
     ["Impermeabilização testada", "Reboco concluído", "Contrapiso conferido"]},
    {"Acabamentos, esquadrias e pintura", 7, 4,
     ["Esquadrias instaladas", "Revestimentos concluídos", "Pintura finalizada"]},
    {"Vistoria e regularização", 10, 2,
     ["Vistoria realizada", "Pendências resolvidas", "Regularização conferida"]}
  ]

  @doc "Builds ordered stage parameters, with no dates unless an explicit start was supplied."
  @spec stages(Date.t() | nil) :: [map()]
  def stages(start_date) do
    @stages
    |> Enum.with_index(1)
    |> Enum.map(fn {{name, offset, duration, labels}, position} ->
      {first, last} = dates(start_date, offset, duration)

      %{
        name: name,
        position: position,
        planned_start: first,
        planned_end: last,
        checklist: Enum.map(labels, &%{label: &1, checked: false})
      }
    end)
  end

  @doc "Returns zero-based stage edges. Parallel fronts use start-to-start; technical release remains a real-world prerequisite."
  @spec dependencies() :: [
          {non_neg_integer(), non_neg_integer(), :finish_to_start | :start_to_start}
        ]
  def dependencies,
    do: [
      {0, 1, :start_to_start},
      {1, 2, :finish_to_start},
      {2, 3, :start_to_start},
      {3, 4, :start_to_start},
      {4, 5, :start_to_start},
      {5, 6, :start_to_start}
    ]

  defp dates(nil, _offset, _duration), do: {nil, nil}

  defp dates(start, offset, duration) do
    {Date.shift(start, month: offset), Date.add(Date.shift(start, month: offset + duration), -1)}
  end
end
