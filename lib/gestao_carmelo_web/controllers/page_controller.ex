defmodule GestaoCarmeloWeb.PageController do
  use GestaoCarmeloWeb, :controller

  def home(conn, _params) do
    render(conn, :home)
  end
end
