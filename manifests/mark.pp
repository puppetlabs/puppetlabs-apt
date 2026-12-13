# @summary Manages apt-mark settings
#
# @param setting
#   Specifies the behavior of apt in case of no more dependencies installed
#   https://manpages.debian.org/stable/apt/apt-mark.8.en.html
#
define apt::mark (
  Enum['auto','manual','hold','unhold'] $setting,
) {
  if $title !~ /^[a-z0-9][a-z0-9.+\-]+$/ {
    fail("Invalid package name: ${title}")
  }

  # unhold has no show action, so only run it when the package is held.
  $action = $setting ? {
    'unhold' => 'showhold',
    default  => "show${setting}",
  }

  # It would be ideal if we could break out this command in to an array of args, similar
  # to $onlyif_cmd and $command. However, in this case it wouldn't work as expected due
  # to the inclusion of a pipe character.
  # When passed to the exec function, the posix provider will strip everything to the right of the pipe,
  # causing the command to return a full list of packages for the given action.
  # The trade off is to use an interpolated string knowing that action is built from an enum value and
  # title is pre-validated.
  $show_cmd = "/usr/bin/apt-mark ${action} ${title} | grep ${title} -q"

  if $setting == 'unhold' {
    $unless_cmd = undef
    $onlyif_cmd = [['/usr/bin/dpkg', '-l', $title], $show_cmd]
  } else {
    $unless_cmd = [$show_cmd]
    $onlyif_cmd = [['/usr/bin/dpkg', '-l', $title]]
  }

  $command = ['/usr/bin/apt-mark', $setting, $title]

  exec { "apt-mark ${setting} ${title}":
    command => $command,
    onlyif  => $onlyif_cmd,
    unless  => $unless_cmd,
  }
}
