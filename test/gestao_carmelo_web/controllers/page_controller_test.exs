defmodule GestaoCarmeloWeb.PageControllerTest do
  use GestaoCarmeloWeb.ConnCase

  test "GET / redirects to /users/log-in when unauthenticated", %{conn: conn} do
    conn = get(conn, ~p"/")
    assert redirected_to(conn) == ~p"/users/log-in"
  end
end
