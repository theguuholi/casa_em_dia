defmodule CasaEmDiaWeb.Router do
  use CasaEmDiaWeb, :router

  import CasaEmDiaWeb.UserAuth

  pipeline :browser do
    plug :accepts, ["html"]
    plug :fetch_session
    plug :fetch_live_flash
    plug :put_root_layout, html: {CasaEmDiaWeb.Layouts, :root}
    plug :protect_from_forgery

    plug :put_secure_browser_headers, %{
      "content-security-policy" =>
        "default-src 'self'; script-src 'self'; style-src 'self' 'unsafe-inline'; img-src 'self' data:; object-src 'none'; base-uri 'self'; frame-ancestors 'self'"
    }

    plug :fetch_current_scope_for_user
  end

  pipeline :api do
    plug :accepts, ["json"]
  end

  scope "/", CasaEmDiaWeb do
    pipe_through :browser

    get "/", PageController, :home
  end

  # Other scopes may use custom stacks.
  # scope "/api", CasaEmDiaWeb do
  #   pipe_through :api
  # end

  # Enable LiveDashboard and Swoosh mailbox preview in development
  if Application.compile_env(:casa_em_dia, :dev_routes) do
    # If you want to use the LiveDashboard in production, you should put
    # it behind authentication and allow only admins to access it.
    # If your application does not have an admins-only section yet,
    # you can use Plug.BasicAuth to set up some basic authentication
    # as long as you are also using SSL (which you should anyway).
    import Phoenix.LiveDashboard.Router

    scope "/dev" do
      pipe_through :browser

      live_dashboard "/dashboard", metrics: CasaEmDiaWeb.Telemetry
      forward "/mailbox", Plug.Swoosh.MailboxPreview
    end
  end

  ## Authentication routes

  scope "/", CasaEmDiaWeb do
    pipe_through [:browser, :redirect_if_user_is_authenticated]

    live_session :redirect_if_user_is_authenticated,
      on_mount: [{CasaEmDiaWeb.UserAuth, :redirect_if_user_is_authenticated}] do
      live "/users/register", UserRegistrationLive, :new
      live "/users/log_in", UserLoginLive, :new
      live "/users/reset_password", UserForgotPasswordLive, :new
      live "/users/reset_password/:token", UserResetPasswordLive, :edit
    end

    post "/users/log_in", UserSessionController, :create
  end

  scope "/", CasaEmDiaWeb do
    pipe_through [:browser, :require_authenticated_user]

    live_session :require_authenticated_user,
      on_mount: [{CasaEmDiaWeb.UserAuth, :ensure_authenticated}] do
      live "/planning-preview", PlanningPreviewLive.Index, :index
      live "/planning-preview/stage", PlanningPreviewLive.Show, :show
      live "/planning-preview/expenses/new", PlanningPreviewLive.Form, :new
      live "/planning-preview/expenses/example/edit", PlanningPreviewLive.Form, :edit
      live "/projects", ProjectLive.Index, :index
      live "/projects/new", ProjectLive.Form, :new
      live "/projects/:id/edit", ProjectLive.Form, :edit
      live "/projects/:id", ProjectLive.Show, :show
      live "/projects/:project_id/land", ProjectLandLive.Show, :show
      live "/projects/:project_id/land/new", ProjectLandLive.Form, :new
      live "/projects/:project_id/land/edit", ProjectLandLive.Form, :edit
      live "/projects/:project_id/rooms", ProjectRoomLive.Index, :index
      live "/projects/:project_id/decision", ProjectDecisionLive.Index, :index
      live "/projects/:project_id/budget", ProjectBudgetLive.Index, :index
      live "/projects/:project_id/design-costs", ProjectDesignLive.Index, :index
      live "/users/settings", UserSettingsLive, :edit
      live "/users/settings/confirm_email/:token", UserSettingsLive, :confirm_email
    end
  end

  scope "/", CasaEmDiaWeb do
    pipe_through [:browser]

    delete "/users/log_out", UserSessionController, :delete

    live_session :current_scope,
      on_mount: [{CasaEmDiaWeb.UserAuth, :mount_current_scope}] do
      live "/users/confirm/:token", UserConfirmationLive, :edit
      live "/users/confirm", UserConfirmationInstructionsLive, :new
    end
  end
end
