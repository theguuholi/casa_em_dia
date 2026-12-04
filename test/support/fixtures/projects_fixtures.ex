defmodule CasaEmDia.ProjectsFixtures do
  @moduledoc "Project fixtures that always declare an owning account and valid IBGE references."
  alias CasaEmDia.Accounts.Scope
  alias CasaEmDia.GeographyFixtures
  alias CasaEmDia.Projects

  def project_attributes(attrs \\ %{}) do
    Enum.into(attrs, %{
      name: "Casa Peniel",
      address: "Rua das Flores, 100, casa 2",
      state_id: 35,
      city_ibge_code: 3_533_403,
      financing_approved: true,
      target_months: 12,
      current_residents: 4,
      future_residents: 4,
      construction_standard: :normal
    })
  end

  def project_fixture(user, attrs \\ %{}) do
    GeographyFixtures.geography_fixture()

    {:ok, project} =
      Projects.create_project(Scope.for_user(user), project_attributes(attrs))

    Projects.get_project!(Scope.for_user(user), project.id)
  end

  def legacy_design_project_fixture(user) do
    project = project_fixture(user)

    CasaEmDia.DesignCosts.save_checklist(Scope.for_user(user), project.id, %{
      "architecture" => "true"
    })

    project
  end
end
