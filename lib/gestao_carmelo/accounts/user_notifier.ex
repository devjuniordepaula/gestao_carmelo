defmodule GestaoCarmelo.Accounts.UserNotifier do
  import Swoosh.Email

  alias GestaoCarmelo.Mailer
  alias GestaoCarmelo.Accounts.User

  # Delivers the email using the application mailer.
  defp deliver(recipient, subject, body) do
    email =
      new()
      |> to(recipient)
      |> from({"GestaoCarmelo", "contact@example.com"})
      |> subject(subject)
      |> text_body(body)

    with {:ok, _metadata} <- Mailer.deliver(email) do
      {:ok, email}
    end
  end

  @doc """
  Deliver instructions to update a user email.
  """
  def deliver_update_email_instructions(user, url) do
    deliver(user.email, "Update email instructions", """

    ==============================

    Hi #{user.email},

    You can change your email by visiting the URL below:

    #{url}

    If you didn't request this change, please ignore this.

    ==============================
    """)
  end

  @doc """
  Deliver instructions to log in with a magic link.
  """
  def deliver_login_instructions(user, url) do
    case user do
      %User{confirmed_at: nil} -> deliver_confirmation_instructions(user, url)
      _ -> deliver_magic_link_instructions(user, url)
    end
  end

  defp deliver_magic_link_instructions(user, url) do
    deliver(user.email, "Log in instructions", """

    ==============================

    Hi #{user.email},

    You can log into your account by visiting the URL below:

    #{url}

    If you didn't request this email, please ignore this.

    ==============================
    """)
  end

  defp deliver_confirmation_instructions(user, url) do
    deliver(user.email, "Confirmation instructions", """

    ==============================

    Hi #{user.email},

    You can confirm your account by visiting the URL below:

    #{url}

    If you didn't create an account with us, please ignore this.

    ==============================
    """)
  end

  @doc """
  Envia e-mail de convite com link para primeiro acesso / definição de senha.
  """
  def deliver_invite_instructions(user, url) do
    deliver(user.email, "Convite para acessar o Gestão Carmelo", """
    ==============================

    Olá, #{user.full_name || user.email}!

    Você foi convidado para acessar o sistema Gestão Carmelo.
    Para ativar sua conta e definir sua senha, acesse o link abaixo:

    #{url}

    Se você não esperava este convite, ignore este e-mail.

    ==============================
    """)
  end
end
