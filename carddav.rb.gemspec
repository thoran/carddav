require_relative './lib/CardDAV/VERSION'

class Gem::Specification
  def dependencies=(gems)
    gems.each{|gem| add_dependency(*gem)}
  end

  def development_dependencies=(gems)
    gems.each{|gem| add_development_dependency(*gem)}
  end
end

Gem::Specification.new do |spec|
  spec.name = 'carddav.rb'
  spec.version = CardDAV::VERSION

  spec.summary = "A Ruby CardDAV client library."
  spec.description = "A Ruby CardDAV client library (RFC 6352)."

  spec.author = 'thoran'
  spec.email = 'code@thoran.com'
  spec.homepage = 'https://github.com/thoran/carddav'
  spec.license = 'MIT'

  spec.required_ruby_version = '>= 3.2'
  spec.require_paths = ['lib']

  spec.files = [
    'carddav.rb.gemspec',
    'CHANGELOG',
    'Gemfile',
    'LICENSE',
    'Rakefile',
    'README.md',
    Dir['lib/**/*.rb'],
    Dir['test/**/*.rb']
  ].flatten

  spec.dependencies = [
    ['webdav', '~> 0.2']
  ]

  spec.development_dependencies = [
    ['minitest', '~> 6.0'],
    ['minitest-mock'],
    ['rake'],
    ['vcr', '~> 6.0'],
    ['webmock', '~> 3.0']
  ]
end
