defmodule GestaoCarmeloWeb.Plugs.LoginRateLimiterTest do
  use GestaoCarmeloWeb.ConnCase, async: false

  alias GestaoCarmeloWeb.Plugs.LoginRateLimiter

  setup do
    LoginRateLimiter.reset!()
    :ok
  end

  test "permite até o limite e bloqueia com 429 depois", %{conn: conn} do
    opts = LoginRateLimiter.init(limit: 2, window_ms: 60_000)

    conn1 =
      conn
      |> Map.put(:method, "POST")
      |> LoginRateLimiter.call(opts)

    refute conn1.halted

    conn2 =
      build_conn(:post, "/users/log-in")
      |> LoginRateLimiter.call(opts)

    refute conn2.halted

    conn3 =
      build_conn(:post, "/users/log-in")
      |> LoginRateLimiter.call(opts)

    assert conn3.halted
    assert conn3.status == 429
    assert get_resp_header(conn3, "retry-after") == ["60"]
  end
end
