# test/integration_test.rb

require_relative './helper'
require_relative './vcr_helper'

describe 'CardDAV integration' do
  let(:carddav){carddav_client}

  let(:contacts_query_body) do
    <<~XML
      <?xml version="1.0" encoding="UTF-8"?>
      <c:addressbook-query xmlns:d="DAV:" xmlns:c="urn:ietf:params:xml:ns:carddav">
        <d:prop>
          <d:getetag/>
          <c:address-data/>
        </d:prop>
        <c:filter>
          <c:prop-filter name="FN">
            <c:text-match collation="i;unicode-casemap" match-type="contains">a</c:text-match>
          </c:prop-filter>
        </c:filter>
      </c:addressbook-query>
    XML
  end

  it "discovers principal, home-set and addressbooks as bare URL strings" do
    with_carddav_cassette('discovery') do
      principal = carddav.current_user_principal
      _(principal).must_be_kind_of String
      _(principal).wont_include '<'
      home = carddav.addressbook_home_set(principal)
      _(home).must_be_kind_of String
      _(home).wont_include '<'
      addressbooks = carddav.addressbooks(home)
      _(addressbooks).must_be_kind_of Array
      addressbooks.each do |href|
        _(href).must_be_kind_of String
        _(href).wont_include '<'
      end
    end
  end

  it "queries the first addressbook and returns CardDAV resources" do
    with_carddav_cassette('addressbook_query') do
      addressbook = carddav.addressbooks.first
      skip 'no addressbooks on this account' unless addressbook
      result = carddav.addressbook_query(addressbook, body: contacts_query_body)
      _(result).must_be_kind_of CardDAV::MultiStatus
      result.resources.each{|resource| _(resource).must_be_kind_of CardDAV::Resource}
    end
  end
end
