defmodule Peridiod.Configurator.TPM2TSS do
  require Logger
  def config(%{"certificate_path" => cert_path, "private_key_path" => key_path}, base_config) do
    {:ok, engine} = :crypto.ensure_engine_loaded("tpm2tss", "/usr/lib/engines-3/tpm2tss.so")
    privkey = %{algorithm: :rsa, engine: engine, key_id: key_path}

    ssl_opts =
      base_config.ssl
      |> Keyword.put(:certfile, cert_path)
      |> Keyword.put(:key, privkey)

    %{base_config | ssl: ssl_opts}
  end

  def config(_, base_config) do
    Logger.error("key_pair_source file requires certificate_path and private_key_path to be passed as key_pair_options")
    base_config
  end
end
