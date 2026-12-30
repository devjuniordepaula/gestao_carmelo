defmodule GestaoCarmeloWeb.PageController do
  use GestaoCarmeloWeb, :controller

  alias GestaoCarmeloWeb.UserAuth

  def home(conn, _params) do
    if conn.assigns[:current_scope] && conn.assigns.current_scope.user do
      redirect(conn, to: UserAuth.signed_in_path(conn))
    else
      redirect(conn, to: ~p"/users/log-in")
    end
  end
end
