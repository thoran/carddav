# CardDAV/Resource.rb
# CardDAV::Resource

require 'webdav'

class CardDAV < WebDAV
  class Resource
    attr_reader :hash

    def href
      hash[:href]
    end

    def status
      hash[:status]
    end

    def propstats
      hash[:propstats]
    end

    # Navigation accessors. Strictly navigation, not parsing: they return the
    # underlying vCard string or value.

    def address_data
      property(NAMESPACE, 'address-data')
    end

    def addressbook_description
      property(NAMESPACE, 'addressbook-description')
    end

    def supported_address_data
      property(NAMESPACE, 'supported-address-data')
    end

    def max_resource_size
      property(NAMESPACE, 'max-resource-size')
    end

    # Matches an <addressbook> element (under any namespace prefix) in the
    # serialised resourcetype, rather than a bare 'addressbook' substring (RFC 6352
    # §5.2). There is no addressbook-proxy collision as there is for calendars, but
    # the namespaced-element match is kept for symmetry and safety.
    def is_addressbook?
      resource_type.match?(%r{<(?:\w+:)?addressbook(?:\s[^>]*)?/?>})
    end

    private

    def initialize(hash)
      @hash = hash
    end

    def properties
      @properties ||= propstats.each_with_object({}) do |propstat, result|
        result.merge!(propstat[:properties])
      end
    end

    def property(namespace, name)
      properties.dig(namespace, name)
    end

    def resource_type
      property(DAV_NAMESPACE, 'resourcetype').to_s
    end
  end
end
