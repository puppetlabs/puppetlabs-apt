# frozen_string_literal: true

require 'spec_helper_acceptance'

CONF_FILE = '/etc/apt/apt.conf.d/50acceptance-conf'

describe 'apt::conf' do
  context 'with a custom apt configuration file' do
    let(:pp) do
      <<-MANIFEST
        include apt
        apt::conf { 'acceptance-conf':
          content  => 'Acquire::Retries "7";',
          priority => 50,
        }
      MANIFEST
    end

    before(:each) do
      retry_on_error_matching do
        idempotent_apply(pp)
      end
    end

    it 'writes the configuration file with the managed header' do
      content = run_shell("cat #{CONF_FILE}").stdout
      expect(content).to eq(<<~CONTENT.chomp)
        // This file is managed by Puppet. DO NOT EDIT.
        Acquire::Retries "7";
      CONTENT
    end

    it 'sets the file mode to 0644' do
      expect(run_shell("stat -c %a #{CONF_FILE}").stdout.strip).to eq('644')
    end

    it 'is loaded by apt-config' do
      expect(run_shell('apt-config dump').stdout).to include('Acquire::Retries "7";')
    end

    context 'when the configuration file is absent' do
      let(:absent_pp) do
        <<-MANIFEST
          include apt
          apt::conf { 'acceptance-conf':
            ensure => 'absent',
          }
        MANIFEST
      end

      before(:each) do
        retry_on_error_matching do
          apply_manifest(absent_pp, catch_failures: true)
        end
      end

      it 'removes the configuration file' do
        expect(run_shell("test ! -e #{CONF_FILE}").exit_code).to be_zero
      end

      it 'is no longer reported by apt-config' do
        expect(run_shell('apt-config dump').stdout).not_to include('Acquire::Retries "7";')
      end
    end
  end
end
