require "test_helper"

class EditionsControllerTest < ActionDispatch::IntegrationTest
  include WordTestHelper

  PNG = Base64.decode64( "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==" )

  def send_files( files, details: nil, time_zone: nil )
    details ||= files.values.map { |bytes| { sha256: Digest::SHA256.hexdigest( bytes ), written_at: Time.utc( 2026, 1, 2, 3, 4, 5 ).to_i * 1000 } }
    uploads = files.map { |name, bytes| Rack::Test::UploadedFile.new( StringIO.new( bytes ), "application/octet-stream", original_filename: name ) }
    post backend_journal_path, params: { files: uploads, details: details.to_json, time_zone: time_zone }
  end

  test "the journal's files are an admin's alone" do
    edition = editions( :published )

    [ nil, :two ].each do |name|
      sign_in_as( users( name ) ) if name
      get backend_journal_path
      assert_redirected_to root_path
      get edition_path( edition )
      assert_redirected_to root_path
      assert_no_difference( [ "Edition.count", "JournalFolder.names.length" ] ) do
        send_files( { "zion.md" => "Zion" } )
        delete edition_path( edition )
        patch publish_edition_path( editions( :draft ) )
        patch edition_path( edition ), params: { article: "" }
      end
      assert_nil editions( :draft ).reload.published_at
    end
  end

  test "files come in whole, with the date they were last changed at, and wait to be published" do
    sign_in_as( users( :one ) )
    bytes = word_file( word_paragraph( "The text." ) )

    assert_difference( "Edition.waiting.count", 2 ) { send_files( { "a day in Zion.docx" => bytes, "canyon.png" => PNG, "bryce.md" => "Bryce" } ) }

    assert_equal [ "a day in Zion.docx", "bryce.md", "canyon.png" ], JournalFolder.names
    assert_equal bytes, JournalFolder.read( "a day in Zion.docx" )
    assert_equal Time.utc( 2026, 1, 2, 3, 4, 5 ), Edition.find_by!( file_name: "bryce.md" ).dated_at

    follow_redirect!
    assert_select ".file_name", text: "a day in Zion.docx"
    assert_select "form[action$='/publish'] button", text: "Publish", minimum: 2
  end

  test "a file damaged on the way is refused, and the others come in" do
    sign_in_as( users( :one ) )
    details = [ { sha256: Digest::SHA256.hexdigest( "Zion" ) }, { sha256: Digest::SHA256.hexdigest( "Bryce" ) } ]

    send_files( { "zion.md" => "Zio", "bryce.md" => "Bryce" }, details: details )

    assert_equal [ "bryce.md" ], JournalFolder.names
    assert_match "zion.md was damaged on the way.", flash[ :alert ]
  end

  test "a file the journal doesn't read is refused, in words" do
    sign_in_as( users( :one ) )

    send_files( { "zion.docx" => "not a Word file", "zion.pages" => "a" } )

    assert_empty JournalFolder.names
    assert_match "zion.docx: Not a Word file.", flash[ :alert ]
    assert_match "The journal doesn’t read .pages.", flash[ :alert ]
  end

  test "nothing sent is told" do
    sign_in_as( users( :one ) )

    post backend_journal_path

    assert_equal "No file.", flash[ :alert ]
  end

  test "a date with no time zone is one of the place the file is sent from" do
    sign_in_as( users( :one ) )

    send_files( { "2026-07-01T1200 zion.md" => "Zion" }, time_zone: "Asia/Tokyo" )

    assert_equal Time.utc( 2026, 7, 1, 3 ), Edition.find_by!( file_name: "2026-07-01T1200 zion.md" ).dated_at
  end

  test "a file comes back as it came in" do
    sign_in_as( users( :one ) )
    bytes = Random.bytes( 100 ).prepend( "Text " )
    Edition.receive( "zion.md", bytes )

    get edition_path( Edition.find_by!( file_name: "zion.md" ) )

    assert_equal bytes.b, response.body.b
    assert_match "attachment; filename=\"zion.md\"", response.headers[ "Content-Disposition" ]
    assert_equal "sha-256=:#{ Digest::SHA256.base64digest( bytes ) }:", response.headers[ "Repr-Digest" ]
  end

  test "publishing puts the article in the journal, or schedules it" do
    sign_in_as( users( :one ) )
    now, later = Edition.receive( "2026-01-01 zion.md", "Zion" ), Edition.receive( "2999-01-01 bryce.md", "Bryce" )

    patch publish_edition_path( now )
    assert_equal "Published.", flash[ :notice ]
    patch publish_edition_path( later )
    assert_match "It will come out on", flash[ :notice ]

    assert now.article.reload.published?
    assert_not later.article.reload.published?
  end

  test "a file is an update of the article it is given to, or takes the place of a former file" do
    sign_in_as( users( :one ) )
    first, second, third = [ "zion.md", "le canyon.fr.md", "the canyon.md" ].map { |name| Edition.receive( name, name ).tap( &:publish ) }

    patch edition_path( second ), params: { article: "zion" }
    assert_equal first.article, second.reload.article

    patch edition_path( third ), params: { in_place_of: first.id }
    assert_equal first.article, third.reload.article
    assert first.reload.replaced_at
    assert_equal third, first.article.reload.edition_for( "en" )
  end

  test "deleting a file takes it off the server, and its article with the last one" do
    sign_in_as( users( :one ) )
    edition = Edition.receive( "zion.md", "Zion" )

    assert_difference( "Article.count", -1 ) { delete edition_path( edition ) }

    assert_empty JournalFolder.names
  end

  test "a picture is served to anyone once a text that names it is published, and to an admin alone before" do
    Edition.receive( "canyon.png", PNG )
    edition = Edition.receive( "zion.md", "![A canyon](canyon.png)" )

    get journal_picture_path( name: "canyon.png" )
    assert_response :not_found

    edition.publish
    get journal_picture_path( name: "canyon.png" )
    assert_response :success
    assert_equal [ "image/png", PNG ], [ response.media_type, response.body.b ]

    get journal_picture_path( name: "zion.md" )
    assert_response :not_found
  end

  test "a picture inside a Word file is served in the same way, and nothing else of the file is" do
    drawing = '<w:p><w:r><w:drawing><wp:inline><wp:extent cx="9525" cy="9525"/><wp:docPr id="1" name="x"/><a:graphic><a:graphicData><pic:pic><pic:blipFill><a:blip r:embed="rId_image1.png"/></pic:blipFill></pic:pic></a:graphicData></a:graphic></wp:inline></w:drawing></w:r></w:p>'
    edition = Edition.receive( "zion.docx", word_file( drawing, pictures: { "image1.png" => PNG } ) )
    address = document_picture_path( document: "zion.docx", name: "image1.png" )

    get address
    assert_response :not_found

    edition.publish
    get address
    assert_equal PNG, response.body.b
    assert_includes edition.body, address

    get document_picture_path( document: "zion.docx", name: "document.xml" )
    assert_response :not_found
  end

  test "no name leads out of the journal's folder" do
    sign_in_as( users( :one ) )

    [ "..%2F..%2F..%2Fconfig%2Fmaster.key", "%2Fetc%2Fpasswd", "..%2Fjournal.log", ".hidden" ].each do |name|
      get "/journal/pictures/#{ name }"
      assert_response :not_found, name
    end
  end
end

#	editions_controller_test.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
