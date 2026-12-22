# frozen_string_literal: true

require 'spec_helper_acceptance'

AUTH_FILE = '/etc/apt/auth.conf.d/acceptance-auth.conf'

describe 'apt::auth' do
  context 'with an authenticated machine' do
    let(:pp) do
      <<-MANIFEST
        include apt
        apt::auth { 'acceptance-auth':
          machine  => 'apt.example.com',
          login    => 'testlogin',
          password => 'testpassword',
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

    it 'writes the auth file' do
      expect(run_shell("cat #{AUTH_FILE}").stdout).to eq(expected_content)
    end

    it 'restricts the auth file to the apt user' do
      expect(run_shell("stat -c '%a %U %G' #{AUTH_FILE}").stdout.strip).to eq('600 _apt root')
    end

    it 'keeps apt-get update working with the auth file in place' do
      expect(run_shell('apt-get update 2>&1').stdout).not_to match(%r{auth\.conf})
    end

    context 'when the auth entry is absent' do
      let(:absent_pp) do
        <<-MANIFEST
          include apt
          apt::auth { 'acceptance-auth':
            ensure  => 'absent',
            machine => 'apt.example.com',
          }
        MANIFEST
      end

      before(:each) do
        retry_on_error_matching do
          apply_manifest(absent_pp, catch_failures: true)
        end
      end

      it 'removes the auth file' do
        expect(run_shell("test ! -e #{AUTH_FILE}").exit_code).to be_zero
      end
    end
  end
end
