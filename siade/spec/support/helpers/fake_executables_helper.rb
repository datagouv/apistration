module FakeExecutablesHelper
  def run_with_fake_executables(command, executables)
    Dir.mktmpdir do |directory|
      executables.each do |name, body|
        path = File.join(directory, name)
        File.write(path, "#!/bin/bash\n#{body}\n")
        File.chmod(0o755, path)
      end

      path = [directory, ENV.fetch('PATH')].join(File::PATH_SEPARATOR)
      Open3.capture2e({ 'PATH' => path, 'HOME' => directory }, command, chdir: Rails.root.to_s)
    end
  end
end
