# test/CardDAV/MultiStatus_test.rb

require_relative '../helper'

describe CardDAV::MultiStatus do
  let(:body) do
    <<~XML
      <?xml version="1.0" encoding="UTF-8"?>
      <d:multistatus xmlns:d="DAV:" xmlns:c="urn:ietf:params:xml:ns:carddav">
        <d:response>
          <d:href>/addressbooks/user/contacts/</d:href>
          <d:propstat>
            <d:prop>
              <d:resourcetype>
                <d:collection/>
                <c:addressbook/>
              </d:resourcetype>
              <c:addressbook-description>Work contacts</c:addressbook-description>
            </d:prop>
            <d:status>HTTP/1.1 200 OK</d:status>
          </d:propstat>
        </d:response>
        <d:response>
          <d:href>/addressbooks/user/personal/</d:href>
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
  end
  let(:multistatus){CardDAV::MultiStatus.new(MockResponse.new(code: '207', message: 'Multi-Status', body: body))}
  let(:contacts){multistatus.resources[0]}
  let(:contacts_properties){contacts.propstats.first[:properties]}

  it "parses one resource per response element" do
    _(multistatus.resources.size).must_equal 2
  end

  it "wraps every response as a CardDAV::Resource" do
    _(multistatus.resources.map(&:class).uniq).must_equal [CardDAV::Resource]
  end

  it "preserves response order" do
    _(multistatus.resources.collect(&:href)).must_equal ['/addressbooks/user/contacts/', '/addressbooks/user/personal/']
  end

  it "keeps a pretty-printed nested property as serialised markup, not whitespace" do
    _(contacts_properties[CardDAV::DAV_NAMESPACE]['resourcetype']).must_match(%r{<(?:\w+:)?addressbook})
  end

  it "keeps a flat property's text" do
    _(contacts_properties[CardDAV::NAMESPACE]['addressbook-description']).must_equal 'Work contacts'
  end
end
