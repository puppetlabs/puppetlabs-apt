# frozen_string_literal: true

require 'spec_helper'

describe 'apt::auth', type: :define do
  let(:pre_condition) { 'class { "apt": }' }

  let :facts do
    {
      os: {
        family: 'Debian',
        name: 'Debian',
        release: {
          major: '9',
          full: '9.0',
        },
        distro: {
          codename: 'stretch',
          id: 'Debian',
        },
      },
    }
  end

  let(:title) { 'puppetlabs' }

  context 'with defaults' do
    it { is_expected.to raise_error(Puppet::PreformattedError, %r{login and password are required when ensure is 'present'}) }
  end

  context 'with login and password' do
    let :params do
      {
        'machine' => 'apt.example.com',
        'login' => 'user',
        'password' => 'secret',
      }
    end

    let(:expected_attributes) do
      {
        ensure: 'present',
        owner: '_apt',
        group: 'root',
        mode: '0600',
        content: sensitive("machine apt.example.com\nlogin user\npassword secret\n"),
      }
    end

    it { is_expected.to contain_file('/etc/apt/auth.conf.d/puppetlabs.conf').with(expected_attributes).that_notifies('Class[Apt::Update]') }
  end

  context 'with ensure absent and no login or password' do
    let :params do
      {
        'ensure' => 'absent',
      }
    end

    it { is_expected.to contain_file('/etc/apt/auth.conf.d/puppetlabs.conf').with_ensure('absent') }
  end
end
