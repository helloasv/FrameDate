require 'yaml'
require 'json'

# Use the regular project as the source of truth. All capture settings and
# the second copy of the widget view live in this CI-only simulator spec.
project = YAML.load_file('project.yml')
app = project['targets']['FrameDate']
app['sources'] << { 'path' => 'CaptureSupport' }
project['targets']['FrameDateWidget']['sources'] << { 'path' => 'CaptureSupport/CaptureFixture.swift' }
app['sources'] << { 'path' => 'Widget/FrameDateWidget.swift' }
app['settings']['base']['SWIFT_ACTIVE_COMPILATION_CONDITIONS'] = '$(inherited) FRAMEDATE_CAPTURE FRAMEDATE_HOST'
project['targets']['FrameDateWidget']['settings']['base']['SWIFT_ACTIVE_COMPILATION_CONDITIONS'] = '$(inherited) FRAMEDATE_CAPTURE'
project['targets']['FrameDateCaptureTests'] = {
  'type' => 'bundle.ui-testing', 'platform' => 'iOS',
  'sources' => [{ 'path' => 'CaptureTests' }],
  'dependencies' => [{ 'target' => 'FrameDate' }],
  'settings' => { 'base' => {
    'PRODUCT_BUNDLE_IDENTIFIER' => 'io.github.helloasv.FrameDate.CaptureTests',
    'TEST_TARGET_NAME' => 'FrameDate', 'GENERATE_INFOPLIST_FILE' => 'YES'
  } }
}
project['schemes']['FrameDateCapture'] = {
  'build' => { 'targets' => { 'FrameDate' => 'all', 'FrameDateWidget' => 'all', 'FrameDateCaptureTests' => ['test'] } },
  'test' => { 'targets' => ['FrameDateCaptureTests'] }
}
File.write('capture.generated.json', JSON.pretty_generate(project))
