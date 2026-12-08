defmodule CasaEmDiaWeb.PlanningPreviewLive.Components do
  @moduledoc "Stateless planning preview screens. All values are supplied examples; navigation is owned by the hosting LiveViews."
  use CasaEmDiaWeb, :html
  alias CasaEmDia.Budgets.Estimate
  embed_templates "components/*"
end
