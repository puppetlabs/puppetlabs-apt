# frozen_string_literal: true

require 'spec_helper_acceptance'

SETTING_FILE      = '/etc/apt/apt.conf.d/99acceptance-setting'
PREF_SETTING_FILE = '/etc/apt/preferences.d/acceptance-setting.pref'

describe 'apt::setting' do
  context 'with a conf setting' do
    let(:pp) do
      <<-MANIFEST
        include apt
        apt::setting { 'conf-acceptance-setting':
          priority      => 99,
          content       => 'Acquire::http::Pipeline-Depth "7";',
          notify_update => false,
        }
      MANIFEST
    end

    before(:each) do
      retry_on_error_matching do
        idempotent_apply(pp)
      end
    end

    it 'writes the configuration file to the priority prefixed path' do
      expect(run_shell("cat #{SETTING_FILE}").stdout).to eq('Acquire::http::Pipeline-Depth "7";')
    end

    it 'is loaded by apt-config' do
      expect(run_shell('apt-config dump').stdout).to include('Acquire::http::Pipeline-Depth "7";')
    end

    context 'when the setting is absent' do
      let(:absent_pp) do
        <<-MANIFEST
          include apt
          apt::setting { 'conf-acceptance-setting':
            ensure   => 'absent',
            priority => 99,
          }
        MANIFEST
      end

      before(:each) do
        retry_on_error_matching do
          apply_manifest(absent_pp, catch_failures: true)
        end
      end

      it 'removes the configuration file' do
        expect(run_shell("test ! -e #{SETTING_FILE}").exit_code).to be_zero
      end
    end
  end

  context 'with a pref setting' do
    let(:codename) { run_shell('lsb_release -cs').stdout.strip }

    let(:pp) do
      <<-MANIFEST
        include apt
        apt::setting { 'pref-acceptance-setting':
          content       => "Explanation: apt acceptance test\\nPackage: coreutils\\nPin: release a=#{codename}\\nPin-Priority: 1001\\n",
          notify_update => false,
        }
      MANIFEST
    end

    before(:each) do
      retry_on_error_matching do
        idempotent_apply(pp)
      end
    end

    it 'writes the file to preferences.d without a priority prefix' do
      expect(run_shell("cat #{PREF_SETTING_FILE}").stdout).to include("Pin: release a=#{codename}")
    end

    it 'applies the pref to apt-cache policy' do
      expect(run_shell('apt-cache policy coreutils').stdout).to match(%r{^\s+(?:\*\*\*\s+)?\S+ 1001$})
    end

    context 'when the pref setting is absent' do
      let(:absent_pp) do
        <<-MANIFEST
          include apt
          apt::setting { 'pref-acceptance-setting':
            ensure => 'absent',
          }
        MANIFEST
      end

      before(:each) do
        retry_on_error_matching do
          apply_manifest(absent_pp, catch_failures: true)
        end
      end

      it 'removes the pref file' do
        expect(run_shell("test ! -e #{PREF_SETTING_FILE}").exit_code).to be_zero
      end
    end
  end
end
