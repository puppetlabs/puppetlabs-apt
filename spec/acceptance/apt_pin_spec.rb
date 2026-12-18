# frozen_string_literal: true

require 'spec_helper_acceptance'

PIN_FILE = '/etc/apt/preferences.d/acceptance-pin.pref'

describe 'apt::pin' do
  let(:codename) { run_shell('lsb_release -cs').stdout.strip }

  context 'with a package pinned to a release' do
    let(:pp) do
      <<-MANIFEST
        include apt
        apt::pin { 'acceptance-pin':
          explanation => 'apt acceptance test',
          packages    => 'bash',
          release     => '#{codename}',
          priority    => 1001,
        }
      MANIFEST
    end

    let(:expected_content) do
      <<~CONTENT
        # This file is managed by Puppet. DO NOT EDIT.
        Explanation: apt acceptance test
        Package: bash
        Pin: release a=#{codename}
        Pin-Priority: 1001
      CONTENT
    end

    before(:each) do
      retry_on_error_matching do
        idempotent_apply(pp)
      end
    end

    it 'writes the pin file' do
      expect(run_shell("cat #{PIN_FILE}").stdout).to eq(expected_content)
    end

    it 'sets the file mode to 0644' do
      expect(run_shell("stat -c %a #{PIN_FILE}").stdout.strip).to eq('644')
    end

    it 'reflects the pin priority in apt-cache policy' do
      expect(run_shell('apt-cache policy bash').stdout).to match(%r{^\s+(?:\*\*\*\s+)?\S+ 1001$})
    end

    it 'makes the pinned version the candidate' do
      expect(run_shell('apt-cache policy bash').stdout).to match(%r{Candidate: (\S+)$(?:.*\n)*?\s+(?:\*\*\*\s+)?\1 1001$})
    end

    context 'when the pin is absent' do
      let(:absent_pp) do
        <<-MANIFEST
          include apt
          apt::pin { 'acceptance-pin':
            ensure => 'absent',
          }
        MANIFEST
      end

      before(:each) do
        retry_on_error_matching do
          apply_manifest(absent_pp, catch_failures: true)
        end
      end

      it 'removes the pin file' do
        expect(run_shell("test ! -e #{PIN_FILE}").exit_code).to be_zero
      end

      it 'drops the pin from apt-cache policy' do
        expect(run_shell('apt-cache policy bash').stdout).not_to match(%r{ 1001$})
      end
    end
  end
end
