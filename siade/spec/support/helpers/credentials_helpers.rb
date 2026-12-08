def stub_credential(key, value)
  stub_credential_reader(:[], key, value)
  stub_credential_reader(:fetch, key, value)
end

def stub_credential_reader(reader, key, value)
  allow(Siade.credentials).to receive(reader).and_call_original
  allow(Siade.credentials).to receive(reader).with(key, any_args).and_return(value)
end
