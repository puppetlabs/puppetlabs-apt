# frozen_string_literal: true

require 'spec_helper_acceptance'

SENSITIVE_AUTH_FILE = '/etc/apt/auth.conf.d/acceptance-sensitive.conf'
AUTH_CONF_FILE      = '/etc/apt/auth.conf'

describe 'Sensitive apt auth passwords' do
  context 'with apt::auth' do
    let(:pp) do
      <<-MANIFEST
        include apt
        apt::auth { 'acceptance-sensitive':
          machine  => 'apt.example.com',
          login    => 'testlogin',
          password => Sensitive('testpassword'),
        }
      MANIFEST
    end

    let(:expected_content) do
      <<~CONTENT
        machine apt.example.com
        login testlogin
        password testpassword
      CONTENT
    end

    before(:each) do
      retry_on_error_matching do
        idempotent_apply(pp)
      end
    end

    after(:all) do
      run_shell("rm -f #{SENSITIVE_AUTH_FILE}")
    end

    it 'writes the unwrapped password to the auth file' do
      expect(run_shell("cat #{SENSITIVE_AUTH_FILE}").stdout).to eq(expected_content)
    end

    it 'restricts the auth file to the apt user' do
      expect(run_shell("stat -c '%a %U %G' #{SENSITIVE_AUTH_FILE}").stdout.strip).to eq('600 _apt root')
    end
  end

  context 'with apt auth_conf_entries' do
    let(:pp) do
      <<-MANIFEST
        class { 'apt':
          auth_conf_entries => [
            {
              machine  => 'apt.example.com',
              login    => 'testlogin',
              password => Sensitive('testpassword'),
            },
          ],
        }
      MANIFEST
    end

    let(:expected_content) do
      <<~CONTENT
        // This file is managed by Puppet. DO NOT EDIT.
        machine apt.example.com login testlogin password testpassword
      CONTENT
    end

    before(:each) do
      retry_on_error_matching do
        idempotent_apply(pp)
      end
    end

    after(:all) do
      apply_manifest("class { 'apt': auth_conf_entries => [] }", catch_failures: true)
    end

    it 'writes the unwrapped password to auth.conf' do
      expect(run_shell("cat #{AUTH_CONF_FILE}").stdout).to eq(expected_content)
    end

    it 'restricts auth.conf to the apt user' do
      expect(run_shell("stat -c '%a %U %G' #{AUTH_CONF_FILE}").stdout.strip).to eq('600 _apt root')
    end
  end
end
