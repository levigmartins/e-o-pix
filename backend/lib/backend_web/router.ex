defmodule BackendWeb.Router do
  use BackendWeb, :router
  import BackendWeb.Plugs.Auth, only: [require_authenticated_user: 2]

  pipeline :browser do
    plug :accepts, ["html"]
    plug :fetch_session
    plug :fetch_live_flash
    plug :put_root_layout, html: {BackendWeb.Layouts, :root}
    plug :protect_from_forgery
    plug :put_secure_browser_headers
  end

  pipeline :api do
    plug :accepts, ["json"]
    plug :fetch_session
    plug BackendWeb.Plugs.Auth
  end

  scope "/", BackendWeb do
    pipe_through :browser

    get "/", PageController, :home
  end

  scope "/api", BackendWeb do
    pipe_through :api

    post "/auth/register", AuthController, :register
    post "/auth/login", AuthController, :login
    post "/auth/logout", AuthController, :logout
  end

  scope "/api", BackendWeb do
    pipe_through [:api, :require_authenticated_user]

    get "/me", AuthController, :me
    put "/me", AuthController, :update
    get "/historico", GroupController, :historico

    get "/grupos", GroupController, :index
    post "/grupos", GroupController, :create
    post "/grupos/entrar", GroupController, :join
    get "/grupos/:id", GroupController, :show
    post "/grupos/:grupo_id/encerrar", GroupController, :encerrar

    get "/grupos/:grupo_id/despesas", ExpenseController, :index
    post "/grupos/:grupo_id/despesas", ExpenseController, :create
    delete "/grupos/:grupo_id/despesas/:id", ExpenseController, :delete
    get "/grupos/:grupo_id/saldos", ExpenseController, :saldos

    get "/grupos/:grupo_id/pagamentos", PaymentController, :index
    post "/grupos/:grupo_id/pagamentos", PaymentController, :create
    delete "/grupos/:grupo_id/pagamentos/:id", PaymentController, :delete
    get "/grupos/:grupo_id/pix", PixController, :show

    get "/socket-token", SocketTokenController, :show
  end

  # Other scopes may use custom stacks.
  # scope "/api", BackendWeb do
  #   pipe_through :api
  # end
end
