# test/carddav_test.rb

require_relative './helper'

describe CardDAV do
  let(:base_uri){'https://carddav.example.com/'}
  let(:carddav){CardDAV.new(base_uri, username: 'user', password: 'pass')}

  let(:multistatus_response) do
    MockResponse.new(
      code: '207',
      message: 'Multi-Status',
      body: <<~XML,
        <?xml version="1.0" encoding="UTF-8"?>
        <d:multistatus xmlns:d="DAV:" xmlns:c="urn:ietf:params:xml:ns:carddav">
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
        </d:multistatus>
      XML
    )
  end

  let(:created_response){MockResponse.new(code: '201', message: 'Created', body: '')}

  describe "#mkcol" do
    it "returns a Response" do
      carddav.stub(:request, created_response) do
        result = carddav.mkcol('/addressbooks/user/new/')
        _(result).must_be_kind_of WebDAV::Response
        _(result.code).must_equal 201
      end
    end
  end

  describe "#addressbook_query" do
    it "returns a CardDAV::MultiStatus" do
      carddav.stub(:request, multistatus_response) do
        result = carddav.addressbook_query('/addressbooks/user/contacts/', body: '<c:addressbook-query/>')
        _(result).must_be_kind_of CardDAV::MultiStatus
        _(result.resources.first).must_be_kind_of CardDAV::Resource
      end
    end
  end

  describe "#addressbook_multiget" do
    it "returns a CardDAV::MultiStatus" do
      carddav.stub(:request, multistatus_response) do
        result = carddav.addressbook_multiget('/addressbooks/user/contacts/', body: '<c:addressbook-multiget/>')
        _(result).must_be_kind_of CardDAV::MultiStatus
      end
    end
  end

  describe "#current_user_principal" do
    let(:response) do
      MockResponse.new(code: '207', message: 'Multi-Status', body: <<~XML)
        <?xml version="1.0" encoding="UTF-8"?>
        <d:multistatus xmlns:d="DAV:">
          <d:response>
            <d:href>/</d:href>
            <d:propstat>
              <d:prop><d:current-user-principal><d:href>/dav/principals/user/abc/</d:href></d:current-user-principal></d:prop>
              <d:status>HTTP/1.1 200 OK</d:status>
            </d:propstat>
          </d:response>
        </d:multistatus>
      XML
    end

    it "returns the principal href as a bare URL string" do
      carddav.stub(:request, response) do
        _(carddav.current_user_principal).must_equal '/dav/principals/user/abc/'
      end
    end

    it "PROPFINDs the base URL's path by default, not '/'" do
      dav = CardDAV.new('https://carddav.example.com/dav/', username: 'u', password: 'p')
      captured = nil
      responder = ->(verb, path, **kw){captured = path; response}
      dav.stub(:request, responder) do
        dav.current_user_principal
      end
      _(captured).must_equal '/dav/'
    end

    it "extracts the principal from a pretty-printed (indented) response" do
      pretty = MockResponse.new(code: '207', message: 'Multi-Status', body: <<~XML)
        <?xml version="1.0" encoding="utf-8"?>
        <d:multistatus xmlns:d="DAV:">
          <d:response>
            <d:href>/dav/</d:href>
            <d:propstat>
              <d:prop>
                <d:current-user-principal>
                  <d:href>/dav/principals/user/abc/</d:href>
                </d:current-user-principal>
              </d:prop>
              <d:status>HTTP/1.1 200 OK</d:status>
            </d:propstat>
          </d:response>
        </d:multistatus>
      XML
      carddav.stub(:request, pretty) do
        _(carddav.current_user_principal).must_equal '/dav/principals/user/abc/'
      end
    end
  end

  describe "#addressbook_home_set" do
    let(:response) do
      MockResponse.new(code: '207', message: 'Multi-Status', body: <<~XML)
        <?xml version="1.0" encoding="UTF-8"?>
        <d:multistatus xmlns:d="DAV:" xmlns:c="urn:ietf:params:xml:ns:carddav">
          <d:response>
            <d:href>/dav/principals/user/abc/</d:href>
            <d:propstat>
              <d:prop><c:addressbook-home-set><d:href>/dav/addressbooks/user/abc/</d:href></c:addressbook-home-set></d:prop>
              <d:status>HTTP/1.1 200 OK</d:status>
            </d:propstat>
          </d:response>
        </d:multistatus>
      XML
    end

    it "returns the home-set href as a bare URL string" do
      carddav.stub(:request, response) do
        _(carddav.addressbook_home_set('/dav/principals/user/abc/')).must_equal '/dav/addressbooks/user/abc/'
      end
    end
  end

  describe "#addressbooks" do
    let(:response) do
      MockResponse.new(code: '207', message: 'Multi-Status', body: <<~XML)
        <?xml version="1.0" encoding="UTF-8"?>
        <d:multistatus xmlns:d="DAV:" xmlns:c="urn:ietf:params:xml:ns:carddav" xmlns:cs="http://calendarserver.org/ns/">
          <d:response>
            <d:href>/dav/addressbooks/user/abc/</d:href>
            <d:propstat><d:prop><d:resourcetype><d:collection/></d:resourcetype></d:prop><d:status>HTTP/1.1 200 OK</d:status></d:propstat>
          </d:response>
          <d:response>
            <d:href>/dav/addressbooks/user/abc/contacts/</d:href>
            <d:propstat><d:prop><d:resourcetype><d:collection/><c:addressbook/></d:resourcetype></d:prop><d:status>HTTP/1.1 200 OK</d:status></d:propstat>
          </d:response>
          <d:response>
            <d:href>/dav/addressbooks/user/abc/proxy/</d:href>
            <d:propstat><d:prop><d:resourcetype><d:collection/><cs:addressbook-proxy-read/></d:resourcetype></d:prop><d:status>HTTP/1.1 200 OK</d:status></d:propstat>
          </d:response>
        </d:multistatus>
      XML
    end

    it "returns only the addressbook collection hrefs as bare URL strings" do
      carddav.stub(:request, response) do
        _(carddav.addressbooks('/dav/addressbooks/user/abc/')).must_equal ['/dav/addressbooks/user/abc/contacts/']
      end
    end
  end

  describe "#addressbook_query without a body" do
    it "constructs a filterless prop-request body from the default properties" do
      captured = nil
      responder = ->(verb, path, **kw){captured = kw[:body]; multistatus_response}
      carddav.stub(:request, responder) do
        carddav.addressbook_query('/addressbooks/user/contacts/')
      end
      _(captured).must_include '<c:addressbook-query'
      _(captured).must_include '<d:getetag/>'
      _(captured).must_include '<c:address-data/>'
      _(captured).wont_include '<c:filter>'
    end

    it "uses a supplied body verbatim" do
      captured = nil
      responder = ->(verb, path, **kw){captured = kw[:body]; multistatus_response}
      carddav.stub(:request, responder) do
        carddav.addressbook_query('/addressbooks/user/contacts/', body: '<custom/>')
      end
      _(captured).must_equal '<custom/>'
    end

    it "emits a prefixed property name verbatim rather than re-namespacing it" do
      captured = nil
      responder = ->(verb, path, **kw){captured = kw[:body]; multistatus_response}
      carddav.stub(:request, responder) do
        carddav.addressbook_query('/addressbooks/user/contacts/', properties: %w{d:sync-token address-data})
      end
      _(captured).must_include '<d:sync-token/>'
      _(captured).wont_include '<c:d:sync-token/>'
    end
  end

  describe "#addressbook_multiget without a body" do
    it "constructs a multiget body from hrefs" do
      captured = nil
      responder = ->(verb, path, **kw){captured = kw[:body]; multistatus_response}
      carddav.stub(:request, responder) do
        carddav.addressbook_multiget('/addressbooks/user/contacts/', hrefs: ['/addressbooks/user/contacts/a.vcf'])
      end
      _(captured).must_include '<c:addressbook-multiget'
      _(captured).must_include '<d:href>/addressbooks/user/contacts/a.vcf</d:href>'
    end

    it "requires hrefs when no body is given" do
      _{carddav.addressbook_multiget('/addressbooks/user/contacts/')}.must_raise ArgumentError
    end
  end
end
