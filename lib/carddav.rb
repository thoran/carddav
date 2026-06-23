# CardDAV.rb
# CardDAV

require 'webdav'

require_relative './CardDAV/MultiStatus'
require_relative './CardDAV/Resource'
require_relative './CardDAV/VERSION'

class CardDAV < WebDAV
  NAMESPACE = 'urn:ietf:params:xml:ns:carddav'
  DAV_NAMESPACE = 'DAV:'

  # Protocol verbs (RFC 6352)

  # RFC 6352 §6.3.1. Extended MKCOL — creates an addressbook collection. CardDAV
  # has no MKCARDDAV: an addressbook is made with a standard MKCOL carrying a body
  # that sets resourcetype to include <c:addressbook/>. Overrides the inherited
  # zero-body WebDAV#mkcol to add the optional body (a deliberate widening, not a
  # shadow). Returns a WebDAV::Response.
  def mkcol(path, body: nil)
    response = request(:mkcol, path, body: body)
    handle_response(response)
  end

  # RFC 6352 §8.6. REPORT with a <c:addressbook-query> body. The filter grammar
  # (prop-filter/text-match) is the caller's XML at Layer 1; a fluent filter
  # builder — which would negotiate CARDDAV:supported-collation-set (§8.3.1) — is
  # reserved for Layer 3.
  def addressbook_query(path, body:, depth: '1')
    report_as_carddav(path, body: body, depth: depth)
  end

  # RFC 6352 §8.7. REPORT with a <c:addressbook-multiget> body.
  def addressbook_multiget(path, body:, depth: '0')
    report_as_carddav(path, body: body, depth: depth)
  end

  # Discovery helpers. Return paths/strings. An object-oriented discovery API
  # (Principal/Addressbook objects) is planned. The CARDDAV:principal-address
  # property (§7.1.2), which identifies a principal's own vCard, is a principal
  # property — reserved for Layer 2 (Objects) alongside CardDAV::Principal, since
  # Layer 1 has no discovery path returning a principal Resource to read it from.

  def current_user_principal(path = discovery_path)
    resource = propfind_as_carddav(path, body: current_user_principal_body, depth: '0').resources.first
    resource&.then{|r| href_property(r, DAV_NAMESPACE, 'current-user-principal')}
  end

  def addressbook_home_set(principal = current_user_principal)
    resource = propfind_as_carddav(principal, body: addressbook_home_set_body, depth: '0').resources.first
    resource&.then{|r| href_property(r, NAMESPACE, 'addressbook-home-set')}
  end

  def addressbooks(home = addressbook_home_set)
    resources = propfind_as_carddav(home, body: addressbooks_body, depth: '1').resources
    resources.select{|resource| resource.is_addressbook?}.collect{|resource| resource.href}
  end

  private

  # Send a REPORT and return the CardDAV-typed multistatus rather than the plain
  # WebDAV one. Constructed from the raw response so the CardDAV resource wrappers
  # are produced by CardDAV::MultiStatus's overridden parse_response.
  def report_as_carddav(path, body:, depth:)
    response = request(:report, path, body: body, headers: {'Depth' => depth})
    raise WebDAV::Error.new(response) if response.code.to_i >= 400
    CardDAV::MultiStatus.new(response)
  end

  # As report_as_carddav, but for PROPFIND. Needed because the inherited #propfind
  # returns a plain WebDAV::MultiStatus whose resources are bare hashes, not
  # CardDAV::Resource wrappers. Discovery relies on the wrappers (#is_addressbook?,
  # #href), so it routes through here.
  def propfind_as_carddav(path, body:, depth:)
    response = request(:propfind, path, body: body, headers: {'Depth' => depth})
    raise WebDAV::Error.new(response) if response.code.to_i >= 400
    CardDAV::MultiStatus.new(response)
  end

  # The discovery properties (current-user-principal, addressbook-home-set) wrap
  # their value in a nested <d:href>. webdav 0.2.0 renders a nested-element
  # property as serialised markup, so the bare URL is lifted back out here.
  # Caveat: when a server pretty-prints, webdav's `text || to_s` returns the
  # leading whitespace text node and the href is lost upstream; recovering that
  # waits for the webdav-objectifies-resources rework.
  def href_property(resource, namespace, name)
    resource.propstats.each do |propstat|
      href = extract_href(propstat[:properties].dig(namespace, name))
      return href if href
    end
    nil
  end

  def extract_href(value)
    return nil unless value
    match = value.match(%r{<(?:\w+:)?href[^>]*>(.*?)</(?:\w+:)?href>}m)
    href = (match ? match[1] : value).strip
    href.empty? ? nil : href
  end

  # Discovery starts from the path of the configured base URL, so a server that
  # does not expose the current-user-principal at '/' is reached by giving its
  # CardDAV context path in the base URL (e.g. https://host/dav/). Falls back to
  # '/' when the base URL has no path.
  def discovery_path
    @uri.path.empty? ? '/' : @uri.path
  end

  def current_user_principal_body
    <<~XML
      <?xml version="1.0" encoding="UTF-8"?>
      <d:propfind xmlns:d="DAV:">
        <d:prop><d:current-user-principal/></d:prop>
      </d:propfind>
    XML
  end

  def addressbook_home_set_body
    <<~XML
      <?xml version="1.0" encoding="UTF-8"?>
      <d:propfind xmlns:d="DAV:" xmlns:c="#{NAMESPACE}">
        <d:prop><c:addressbook-home-set/></d:prop>
      </d:propfind>
    XML
  end

  def addressbooks_body
    <<~XML
      <?xml version="1.0" encoding="UTF-8"?>
      <d:propfind xmlns:d="DAV:">
        <d:prop>
          <d:resourcetype/>
        </d:prop>
      </d:propfind>
    XML
  end
end
