# frozen_string_literal: true

require 'spec_helper_acceptance'

MARK_PACKAGE = 'openssh-server'

describe 'apt::mark' do
  let(:package_pp) do
    <<-MANIFEST
      package { '#{MARK_PACKAGE}': ensure => installed }
    MANIFEST
  end

  let(:pp) do
    <<-MANIFEST
      #{package_pp}
      apt::mark { '#{MARK_PACKAGE}':
        setting => '#{setting}',
        require => Package['#{MARK_PACKAGE}'],
      }
    MANIFEST
  end

  def marked_packages(show)
    run_shell("apt-mark show#{show}").stdout.split
  end

  context 'when holding a package' do
    let(:setting) { 'hold' }

    it 'holds the package' do
      retry_on_error_matching do
        idempotent_apply(pp)
      end
      expect(marked_packages('hold')).to include(MARK_PACKAGE)
    end
  end

  context 'when unholding a package' do
    let(:setting) { 'unhold' }

    it 'releases the package' do
      run_shell("apt-mark hold #{MARK_PACKAGE}")
      retry_on_error_matching do
        idempotent_apply(pp)
      end
      expect(marked_packages('hold')).not_to include(MARK_PACKAGE)
    end
  end

  context 'when marking a package as automatically installed' do
    let(:setting) { 'auto' }

    it 'marks the package as automatic' do
      retry_on_error_matching do
        idempotent_apply(pp)
      end
      expect(marked_packages('auto')).to include(MARK_PACKAGE)
    end
  end

  context 'when marking a package as manually installed' do
    let(:setting) { 'manual' }

    it 'marks the package as manual' do
      retry_on_error_matching do
        idempotent_apply(pp)
      end
      expect(marked_packages('manual')).to include(MARK_PACKAGE)
    end
  end
end
