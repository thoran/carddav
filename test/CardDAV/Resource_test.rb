# test/CardDAV/Resource_test.rb

require_relative '../helper'

describe CardDAV::Resource do
  let(:addressbook_xml) do
    <<~XML
      <?xml version="1.0" encoding="UTF-8"?>
      <d:multistatus xmlns:d="DAV:" xmlns:c="urn:ietf:params:xml:ns:carddav">
        <d:response>
          <d:href>/addressbooks/user/contacts/</d:href>
          <d:propstat>
            <d:prop>
              <d:resourcetype><d:collection/><c:addressbook/></d:resourcetype>
              <c:addressbook-description>Work contacts</c:addressbook-description>
              <c:supported-address-data>
                <c:address-data-type content-type="text/vcard" version="3.0"/>
              </c:supported-address-data>
              <c:max-resource-size>10485760</c:max-resource-size>
            </d:prop>
            <d:status>HTTP/1.1 200 OK</d:status>
          </d:propstat>
        </d:response>
        <d:response>
          <d:href>/addressbooks/user/contacts/card.vcf</d:href>
          <d:propstat>
            <d:prop>
              <d:getetag>"abc123"</d:getetag>
              <c:address-data>BEGIN:VCARD</c:address-data>
            </d:prop>
            <d:status>HTTP/1.1 200 OK</d:status>
          </d:propstat>
        </d:response>
        <d:response>
          <d:href>/addressbooks/user/addressbook-proxy-read/</d:href>
          <d:propstat>
            <d:prop>
              <d:resourcetype><d:collection/><cs:addressbook-proxy-read xmlns:cs="http://calendarserver.org/ns/"/></d:resourcetype>
            </d:prop>
            <d:status>HTTP/1.1 200 OK</d:status>
          </d:propstat>
        </d:response>
      </d:multistatus>
    XML
  end

  let(:multistatus){CardDAV::MultiStatus.new(MockResponse.new(code: '207', message: 'Multi-Status', body: addressbook_xml))}
  let(:addressbook_resource){multistatus.resources[0]}
  let(:card_resource){multistatus.resources[1]}
  let(:proxy_resource){multistatus.resources[2]}

  it "wraps resources as CardDAV::Resource" do
    _(addressbook_resource).must_be_kind_of CardDAV::Resource
  end

  it "exposes href" do
    _(addressbook_resource.href).must_equal '/addressbooks/user/contacts/'
  end

  it "reads addressbook-description" do
    _(addressbook_resource.addressbook_description).must_equal 'Work contacts'
  end

  it "reads address-data" do
    _(card_resource.address_data).must_equal 'BEGIN:VCARD'
  end

  it "reads supported-address-data as serialised markup" do
    _(addressbook_resource.supported_address_data).must_match %r{<(?:\w+:)?address-data-type\b[^>]*content-type=['"]text/vcard['"][^>]*version=['"]3\.0['"]}
  end

  it "reads max-resource-size" do
    _(addressbook_resource.max_resource_size).must_equal '10485760'
  end

  it "identifies an addressbook collection" do
    _(addressbook_resource.is_addressbook?).must_equal true
  end

  it "identifies a non-addressbook resource" do
    _(card_resource.is_addressbook?).must_equal false
  end

  it "does not mistake an addressbook-proxy collection for an addressbook" do
    _(proxy_resource.is_addressbook?).must_equal false
  end

  it "identifies an addressbook from a pretty-printed (indented) resourcetype" do
    pretty = CardDAV::MultiStatus.new(MockResponse.new(code: '207', message: 'Multi-Status', body: <<~XML))
      <?xml version="1.0" encoding="utf-8"?>
      <d:multistatus xmlns:d="DAV:" xmlns:c="urn:ietf:params:xml:ns:carddav">
        <d:response>
          <d:href>/dav/addressbooks/user/x/contacts/</d:href>
          <d:propstat>
            <d:prop>
              <d:resourcetype>
                <d:collection/>
                <c:addressbook/>
              </d:resourcetype>
            </d:prop>
            <d:status>HTTP/1.1 200 OK</d:status>
          </d:propstat>
        </d:response>
      </d:multistatus>
    XML
    _(pretty.resources.first.is_addressbook?).must_equal true
  end
end
