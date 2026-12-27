defmodule GestaoCarmeloWeb.Plugs.LoginRateLimiter do
  @moduledoc """
  Rate limiter em ETS para proteger POST /users/log-in contra brute-force
  e exaustão de CPU via Pbkdf2.
  """
  use GenServer
  import Plug.Conn

  @table :login_rate_limiter_table
  @default_limit 10
  @default_window_ms 60_000

  ## GenServer (gerencia a tabela ETS e a limpeza periódica)

  def start_link(opts \\ []) do
    GenServer.start_link(__MODULE__, {:server, opts}, name: __MODULE__)
  end

  @impl true
  def init({:server, opts}) do
    window_ms = Keyword.get(opts, :window_ms, @default_window_ms)

    if :ets.whereis(@table) == :undefined do
      :ets.new(@table, [
        :set,
        :public,
        :named_table,
        read_concurrency: true,
        write_concurrency: true
      ])
    end

    schedule_cleanup(window_ms)
    {:ok, %{window_ms: window_ms}}
  end

  ## Plug

  def init(opts) do
    %{
      limit: Keyword.get(opts, :limit, @default_limit),
      window_ms: Keyword.get(opts, :window_ms, @default_window_ms)
    }
  end

  def call(%Plug.Conn{method: "POST"} = conn, %{limit: limit, window_ms: window_ms}) do
    key = client_key(conn)
    count = :ets.update_counter(@table, key, {2, 1}, {key, 0})

    if count > limit do
      retry_after_sec = div(window_ms, 1000)

      conn
      |> put_resp_header("retry-after", Integer.to_string(retry_after_sec))
      |> put_resp_content_type("text/plain")
      |> send_resp(
        429,
        "Muitas tentativas de login. Aguarde #{retry_after_sec} segundos e tente novamente."
      )
      |> halt()
    else
      conn
    end
  end

  def call(conn, _opts), do: conn

  @impl true
  def handle_info(:cleanup, %{window_ms: window_ms} = state) do
    if :ets.whereis(@table) != :undefined do
      :ets.delete_all_objects(@table)
    end

    schedule_cleanup(window_ms)
    {:noreply, state}
  end

  defp schedule_cleanup(window_ms) do
    Process.send_after(self(), :cleanup, window_ms)
  end

  @doc """
  Limpa todos os contadores (útil em testes).
  """
  def reset! do
    if :ets.whereis(@table) != :undefined do
      :ets.delete_all_objects(@table)
    end

    :ok
  end

  defp client_key(conn) do
    ip = conn.remote_ip |> :inet.ntoa() |> to_string()
    {:login_ip, ip}
  end
end
