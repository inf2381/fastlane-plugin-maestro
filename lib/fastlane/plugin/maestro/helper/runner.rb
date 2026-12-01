require 'fastlane_core/print_table'

HighLine.track_eof = false
module Fastlane
  module Maestro
    SENSITIVE_KEY_PATTERN = /password|secret|token|key|credential|auth|passwd/i.freeze

    class Runner

      def self.run(options)
        # Check if maestro is installed
        if command?("maestro")
          # Get path to maestro binary
          maestro_path = `which maestro | xargs`.strip
        else
          UI.error("Maestro is not installed. Please run `bundle exec fastlane run maestro command:'install'`")
          return
        end
        command = [maestro_path]

        unless options[:device].empty? || options[:device].nil?
          command.push("--device", options[:device])
        end

        command.push("test")

        # Flags with a value
        {
          config: "--config",
          debug_output: "--debug-output",
          exclude_tags: "--exclude-tags",
          report_type: "--format",
          include_tags: "--include-tags",
          output: "--output"
        }.each do |key, flag|
          value = options[key]
          next if value.nil? || value.empty?

          command.push(flag, value)

          # Make sure the directory exists for output files
          FileUtils.mkdir_p(File.dirname(value)) if [:debug_output, :output].include?(key)
        end

        # Boolean flags
        {
          continuous: "--continuous",
          flatten_debug_output: "--flatten-debug-output"
        }.each do |key, flag|
          value = options[key]
          next if value.nil? || value.empty? || value == false

          command.push(flag)
        end

        unless options[:env_vars].nil? || options[:env_vars].empty?
          options[:env_vars].each do |key, value|
            command.push("-e", "#{key}=#{value}")
          end
        end

        command.push("#{options[:tests]}")
        UI.message("Running command: #{redacted_command(command)}")
        Dir.chdir(ENV["PWD"]) do
          # TODO: set exception based on parameter `failRun`
          system(*command, out: $stdout, err: :out, exception: true)
        end
      end

      def self.run_deprecated(options)
        # TODO: add possibility to specify maestro path
        maestro_path = ENV["HOME"] + "/.maestro/bin/maestro"

        command = [maestro_path]

        unless options[:device].empty? || options[:device].nil?
          command.push("--device", options[:device])
        end

        command.push("test")

        unless options[:report_type].empty? || options[:report_type].nil?
          command.push("--format", options[:report_type])
        end
        unless options[:output].empty? || options[:output].nil?
          command.push("--output", options[:output])
          # Make sure that the output folder is available
          FileUtils.mkdir_p(File.dirname(options[:output]))
        end
        unless options[:env_vars].nil? || options[:env_vars].empty?
          options[:env_vars].each do |key, value|
            command.push("-e", "#{key}=#{value}")
          end
        end

        command.push("#{options[:tests]}")
        UI.message("Running command: #{redacted_command(command)}")
        Dir.chdir(ENV["PWD"]) do
          # TODO: set exception based on parameter `failRun`
          system(*command, out: $stdout, err: :out, exception: true)
        end
      end

      def self.install
        system("curl -Ls 'https://get.maestro.mobile.dev' | bash", out: $stdout, err: :out, exception: true)
      end

      def self.download_samples
        maestro_path = ENV["HOME"] + "/.maestro/bin/maestro"
        Dir.chdir(ENV["PWD"]) do
          system("#{maestro_path} download-samples", out: $stdout, err: :out, exception: true)
        end
      end

      def self.run_generic(cmd, flags)
        maestro_path = ENV["HOME"] + "/.maestro/bin/maestro"
        command = [maestro_path]
        command.push(cmd)
        command.push(flags)
      end

      def self.command?(name)
        `which #{name}`
        $?.success?
      end

      def self.redacted_command(command)
        result = []
        i = 0
        while i < command.length
          if command[i] == "-e" && i + 1 < command.length
            key, = command[i + 1].split("=", 2)
            redacted = SENSITIVE_KEY_PATTERN.match?(key.to_s) ? "#{key}=********" : command[i + 1]
            result.push("-e", redacted)
            i += 2
          else
            result.push(command[i])
            i += 1
          end
        end
        result.join(" ")
      end
    end
  end
end
