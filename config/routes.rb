Rails.application.routes.draw do
  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  # Render dynamic PWA files from app/views/pwa/* (remember to link manifest in application.html.erb)
  # get "manifest" => "rails/pwa#manifest", as: :pwa_manifest
  # get "service-worker" => "rails/pwa#service_worker", as: :pwa_service_worker

  # Defines the root path route ("/")
  root "pages#gettoknowandcontact"

  resource :registration, only: %i[new create]

  # the old primary — read_path and friends keep their own name below, only the literal URL they
  # generate changes, so nothing that calls read_path/article_path/article_comments_path etc.
  # anywhere else in the app needs to change
  # get    "/journal",                          to: "articles#index"
  # get    "/read",                             to: "articles#index",  as: "read"
  # post   "/read",                             to: "articles#create"
  # get    "/read/new",                         to: "articles#new",    as: "new_article"
  # get    "/read/:identifier",                 to: "articles#show",   as: "article"
  # get    "/read/:identifier/edit",            to: "articles#edit",   as: "edit_article"
  # patch  "/read/:identifier",                 to: "articles#update"
  # delete "/read/:identifier",                 to: "articles#destroy"
  #
  # post   "/read/:article_identifier/comments",             to: "comments#create",  as: "article_comments"
  # patch  "/read/:article_identifier/comments/:id/approve", to: "comments#approve", as: "approve_article_comment"
  # delete "/read/:article_identifier/comments/:id/reject",  to: "comments#reject",  as: "reject_article_comment"
  get    "/read",                             to: "articles#index",  as: "old_read"
  get    "/journal",                          to: "articles#index",  as: "read"
  get    "/journal/:identifier",              to: "articles#show",   as: "article"

  post   "/journal/:article_identifier/comments", to: "comments#create", as: "article_comments"

  # writing an article, publishing one, moderating a comment — none of it a visitor's to reach —
  # only the back end creates or changes this content, so it moved under /backend the same way
  # messages did below. read_path, article_path and article_comments_path (a visitor's own comment)
  # keep their own URL; every helper name below keeps its name too, only backend_article_path is
  # new, for the update/destroy a form aims at article_path today
  # post   "/journal",                          to: "articles#create"
  # get    "/journal/new",                      to: "articles#new",    as: "new_article"
  # get    "/journal/:identifier/edit",         to: "articles#edit",   as: "edit_article"
  # patch  "/journal/:identifier",              to: "articles#update"
  # delete "/journal/:identifier",              to: "articles#destroy"
  # patch  "/journal/:article_identifier/comments/:id/approve", to: "comments#approve", as: "approve_article_comment"
  # delete "/journal/:article_identifier/comments/:id/reject",  to: "comments#reject",  as: "reject_article_comment"
  post   "/backend/journal",                          to: "articles#create"
  get    "/backend/journal/new",                      to: "articles#new",     as: "new_article"
  get    "/backend/journal/:identifier/edit",         to: "articles#edit",    as: "edit_article"
  patch  "/backend/journal/:identifier",              to: "articles#update"
  delete "/backend/journal/:identifier",              to: "articles#destroy", as: "backend_article"

  patch  "/backend/journal/:article_identifier/comments/:id/approve", to: "comments#approve", as: "approve_article_comment"
  delete "/backend/journal/:article_identifier/comments/:id/reject",  to: "comments#reject",  as: "reject_article_comment"

  # the old primary — hall_of_fame_path and friends keep their own name below, only the literal URL changes
  # get    "/hall-of-fame",                     to: "honorees#index",  as: "hall_of_fame"
  # post   "/hall-of-fame",                     to: "honorees#create"
  # get    "/hall-of-fame/new",                 to: "honorees#new",    as: "new_honoree"
  # get    "/hall-of-fame/:identifier",         to: "honorees#show",   as: "honoree"
  # get    "/hall-of-fame/:identifier/edit",    to: "honorees#edit",   as: "edit_honoree"
  # patch  "/hall-of-fame/:identifier",         to: "honorees#update"
  # delete "/hall-of-fame/:identifier",         to: "honorees#destroy"
  get    "/hall-of-fame",                     to: "honorees#index",  as: "old_hall_of_fame"
  get    "/halloffame",                       to: "honorees#index",  as: "hall_of_fame"
  get    "/halloffame/:identifier",           to: "honorees#show",   as: "honoree"

  # an honoree's own new/create/edit/update/destroy is never a visitor's to reach either — only the
  # back end creates or changes this content, moved under /backend the same way. hall_of_fame_path
  # and honoree_path (what a visitor reads) keep their own URL; every helper name below keeps its
  # name too, only backend_honoree_path is new, for the update/destroy a form aims at honoree_path
  # today
  # post   "/halloffame",                       to: "honorees#create"
  # get    "/halloffame/new",                   to: "honorees#new",    as: "new_honoree"
  # get    "/halloffame/:identifier/edit",      to: "honorees#edit",   as: "edit_honoree"
  # patch  "/halloffame/:identifier",           to: "honorees#update"
  # delete "/halloffame/:identifier",           to: "honorees#destroy"
  post   "/backend/halloffame",                          to: "honorees#create"
  get    "/backend/halloffame/new",                      to: "honorees#new",     as: "new_honoree"
  get    "/backend/halloffame/:identifier/edit",         to: "honorees#edit",    as: "edit_honoree"
  patch  "/backend/halloffame/:identifier",              to: "honorees#update"
  delete "/backend/halloffame/:identifier",              to: "honorees#destroy", as: "backend_honoree"

  # the old primary — see_path and friends keep their own name below, only the literal URL changes
  # get    "/gallery",                          to: "albums#index"
  # get    "/see",                              to: "albums#index",    as: "see"
  # post   "/see",                              to: "albums#create"
  # get    "/see/new",                          to: "albums#new",      as: "new_album"
  # get    "/see/stats",                        to: "photo_dwells#index", as: "photo_dwells"
  # get    "/see/stats/events",                 to: "photo_dwell_events#index",   as: "photo_dwell_events"
  # delete "/see/stats/events/:id",             to: "photo_dwell_events#destroy", as: "photo_dwell_event"
  # get    "/see/:identifier",                  to: "albums#show",     as: "album"
  # get    "/see/:identifier/edit",             to: "albums#edit",     as: "edit_album"
  # patch  "/see/:identifier",                  to: "albums#update"
  # delete "/see/:identifier",                  to: "albums#destroy"
  #
  # get    "/see/prints/:identifier",           to: "prints#show",     as: "print"
  #
  # get    "/see/:album_identifier/photos/:id/edit", to: "photos#edit",    as: "edit_photo"
  # patch  "/see/:album_identifier/photos/:id",      to: "photos#update"
  # delete "/see/:album_identifier/photos/:id",      to: "photos#destroy", as: "photo"
  #
  # get    "/see/:album_identifier/passages/new",      to: "passages#new",     as: "new_passage"
  # post   "/see/:album_identifier/passages",          to: "passages#create",  as: "passages"
  # get    "/see/:album_identifier/passages/:id/edit", to: "passages#edit",    as: "edit_passage"
  # patch  "/see/:album_identifier/passages/:id",      to: "passages#update"
  # delete "/see/:album_identifier/passages/:id",      to: "passages#destroy", as: "passage"
  get    "/see",                              to: "albums#index",    as: "old_see"
  get    "/gallery",                          to: "albums#index",    as: "see"
  get    "/gallery/stats",                    to: "photo_dwells#index", as: "photo_dwells"
  get    "/gallery/stats/events",             to: "photo_dwell_events#index",   as: "photo_dwell_events"
  delete "/gallery/stats/events/:id",         to: "photo_dwell_events#destroy", as: "photo_dwell_event"
  get    "/gallery/:identifier",              to: "albums#show",     as: "album"

  get    "/gallery/prints/:identifier",       to: "prints#show",     as: "print"

  # an album's own new/create/edit/update/destroy, and everything about its photos and passages, are
  # never a visitor's to reach — only the back end creates or changes this content, so all of it
  # moved under /backend the same way messages did below. see_path, album_path and print_path (what
  # a visitor reads), and the two dwell reports above, keep their own URL; every helper name below
  # keeps its name too, only backend_album_path is new, for the update/destroy a form aims at
  # album_path today
  # post   "/gallery",                          to: "albums#create"
  # get    "/gallery/new",                      to: "albums#new",      as: "new_album"
  # get    "/gallery/:identifier/edit",         to: "albums#edit",     as: "edit_album"
  # patch  "/gallery/:identifier",              to: "albums#update"
  # delete "/gallery/:identifier",              to: "albums#destroy"
  # get    "/gallery/:album_identifier/photos/:id/edit", to: "photos#edit",    as: "edit_photo"
  # patch  "/gallery/:album_identifier/photos/:id",      to: "photos#update"
  # delete "/gallery/:album_identifier/photos/:id",      to: "photos#destroy", as: "photo"
  # get    "/gallery/:album_identifier/passages/new",      to: "passages#new",     as: "new_passage"
  # post   "/gallery/:album_identifier/passages",          to: "passages#create",  as: "passages"
  # get    "/gallery/:album_identifier/passages/:id/edit", to: "passages#edit",    as: "edit_passage"
  # patch  "/gallery/:album_identifier/passages/:id",      to: "passages#update"
  # delete "/gallery/:album_identifier/passages/:id",      to: "passages#destroy", as: "passage"
  post   "/backend/gallery",                          to: "albums#create"
  get    "/backend/gallery/new",                      to: "albums#new",       as: "new_album"
  get    "/backend/gallery/:identifier/edit",         to: "albums#edit",      as: "edit_album"
  patch  "/backend/gallery/:identifier",              to: "albums#update"
  delete "/backend/gallery/:identifier",              to: "albums#destroy",   as: "backend_album"

  # the picture a year is shown by on the map of the years at the foot of the gallery: chosen by Karl from the year's own page, or put
  # back to the one visitors have looked at longest. Only ever written by the back end too; the map itself is what a visitor reads
  patch  "/backend/gallery/years/:year/cover",        to: "year_covers#update", as: "year_cover"
  delete "/backend/gallery/years/:year/cover",        to: "year_covers#destroy"

  get    "/backend/gallery/:album_identifier/photos/:id/edit", to: "photos#edit",    as: "edit_photo"
  patch  "/backend/gallery/:album_identifier/photos/:id",      to: "photos#update"
  delete "/backend/gallery/:album_identifier/photos/:id",      to: "photos#destroy", as: "photo"

  get    "/backend/gallery/:album_identifier/passages/new",      to: "passages#new",     as: "new_passage"
  post   "/backend/gallery/:album_identifier/passages",          to: "passages#create",  as: "passages"
  get    "/backend/gallery/:album_identifier/passages/:id/edit", to: "passages#edit",    as: "edit_passage"
  patch  "/backend/gallery/:album_identifier/passages/:id",      to: "passages#update"
  delete "/backend/gallery/:album_identifier/passages/:id",      to: "passages#destroy", as: "passage"

  # a Print, the other of the two shapes a gallery post can take — a single photograph on a page of its own,
  # rather than an album's, for one that carries no story of its own to be told alongside others. Only ever
  # written by the back end too; print_path (what a visitor reads) is unaffected, unchanged, above
  get    "/backend/gallery/prints/new",             to: "prints#new",     as: "new_print"
  post   "/backend/gallery/prints",                 to: "prints#create",  as: "backend_prints"
  get    "/backend/gallery/prints/:identifier/edit", to: "prints#edit",    as: "edit_print"
  patch  "/backend/gallery/prints/:identifier",      to: "prints#update"
  delete "/backend/gallery/prints/:identifier",      to: "prints#destroy", as: "backend_print"

  post   "/photos/:id/dwell",                      to: "photo_dwells#create", as: "photo_dwell"

  # get "/listen",                    to: "pages#listen",               as: "listen"
  get "/listen",                    to: "pages#listen",               as: "old_listen"
  get "/records",                   to: "pages#listen",               as: "listen"
  get "/music",                     to: "pages#listen"
  # get "/watch",                     to: "pages#watch",                as: "watch"
  get "/watch",                     to: "pages#watch",                as: "old_watch"
  get "/videos",                    to: "pages#watch",                as: "watch"
  get "/video",                     to: "pages#watch"
  get "/code",                      to: "pages#code",                 as: "code"
  get "/map",                       to: "pages#map",                  as: "map"
  get "/gettoknowandcontact",       to: "pages#gettoknowandcontact",  as: "gettoknowandcontact"
  # no dedicated URL for this page for now — root above still serves it, and gettoknowandcontact_path
  # above stays live since it's the route helper the nav link, the contact form and the
  # skills/milestones/contacts controllers' redirects all depend on; only the guessable vanity
  # aliases below are out
  # get "/about",                     to: "pages#gettoknowandcontact"
  # get "/Karl",                      to: "pages#gettoknowandcontact"
  # get "/karl",                      to: "pages#gettoknowandcontact"
  # get "/KVPB",                      to: "pages#gettoknowandcontact"
  # get "/kvpb",                      to: "pages#gettoknowandcontact"
  # get "/KTGW",                      to: "pages#gettoknowandcontact"
  # get "/ktgw",                      to: "pages#gettoknowandcontact"
  # get "/KarlVincentPierreBertin",   to: "pages#gettoknowandcontact"
  # get "/KarlThomasGeorgeWest",      to: "pages#gettoknowandcontact"
  get "/search",                    to: "pages#search",               as: "search"

  post   "/gettoknowandcontact/contact",             to: "contacts#create",    as: "contact"
  # a milestone or a skill only ever exists to be written by the back end — nothing on this page
  # for a visitor to reach — so both moved under /backend, the same as everything else here. Every
  # helper name below keeps its own name; only the URL changes
  # get    "/gettoknowandcontact/milestones/new",      to: "milestones#new",     as: "new_milestone"
  # post   "/gettoknowandcontact/milestones",          to: "milestones#create", as: "milestones"
  # get    "/gettoknowandcontact/milestones/:id/edit", to: "milestones#edit",    as: "edit_milestone"
  # patch  "/gettoknowandcontact/milestones/:id",      to: "milestones#update"
  # delete "/gettoknowandcontact/milestones/:id",      to: "milestones#destroy", as: "milestone"
  get    "/backend/milestones/new",      to: "milestones#new",     as: "new_milestone"
  post   "/backend/milestones",          to: "milestones#create", as: "milestones"
  get    "/backend/milestones/:id/edit", to: "milestones#edit",    as: "edit_milestone"
  patch  "/backend/milestones/:id",      to: "milestones#update"
  delete "/backend/milestones/:id",      to: "milestones#destroy", as: "milestone"

  # get    "/gettoknowandcontact/skills/new",      to: "skills#new",     as: "new_skill"
  # post   "/gettoknowandcontact/skills",          to: "skills#create", as: "skills"
  # get    "/gettoknowandcontact/skills/:id/edit", to: "skills#edit",    as: "edit_skill"
  # patch  "/gettoknowandcontact/skills/:id",      to: "skills#update"
  # delete "/gettoknowandcontact/skills/:id",      to: "skills#destroy", as: "skill"
  get    "/backend/skills/new",      to: "skills#new",     as: "new_skill"
  post   "/backend/skills",          to: "skills#create", as: "skills"
  get    "/backend/skills/:id/edit", to: "skills#edit",    as: "edit_skill"
  patch  "/backend/skills/:id",      to: "skills#update"
  delete "/backend/skills/:id",      to: "skills#destroy", as: "skill"

  # the old primary — messages_path and friends keep their own name below, only the literal URL changes
  # get    "/messages",                 to: "messages#index",       as: "messages"
  # patch  "/messages/:id/mark_read",   to: "messages#mark_read",   as: "mark_read_message"
  # patch  "/messages/:id/mark_unread", to: "messages#mark_unread", as: "mark_unread_message"
  # post   "/messages/:id/forward",     to: "messages#forward",     as: "forward_message"
  get    "/messages",                       to: "messages#index",       as: "old_messages"
  get    "/backend/inbox",                  to: "messages#index",       as: "messages"
  patch  "/backend/inbox/:id/mark_read",    to: "messages#mark_read",   as: "mark_read_message"
  patch  "/backend/inbox/:id/mark_unread",  to: "messages#mark_unread", as: "mark_unread_message"
  patch  "/backend/inbox/:id/keep",         to: "messages#keep",        as: "keep_message"
  patch  "/backend/inbox/:id/unkeep",       to: "messages#unkeep",      as: "unkeep_message"
  post   "/backend/inbox/:id/forward",      to: "messages#forward",     as: "forward_message"

  get    "/settings",                 to: "settings#edit",        as: "settings"
  patch  "/settings",                 to: "settings#update"

  # The sign-in path is not a fixed word ("session"/"login") but today's rotating token, checked
  # against the database on every request by LoginTokenConstraint — so it is neither a guessable
  # target for credential-stuffing bots nor a static secret baked into the deployed code. Kept last
  # so every more specific route above gets first refusal at matching.
  constraints( LoginTokenConstraint ) do
    get    "/:token/new", to: "sessions#new",     as: "new_session"
    post   "/:token",     to: "sessions#create",  as: "session"
    delete "/:token",     to: "sessions#destroy"
    get    "/:token/end", to: "sessions#destroy", as: "end_session"
  end

  # The site's own page for the error Rails itself raises, at the exact address
  # ActionDispatch::PublicExceptions already sends a request to for that status — config.exceptions_app =
  # routes, in config/application.rb, points here instead of there for every one of the five it ever raises
  # on its own (400/404/406/422/500). Left open to any error status at all, not only those five, is the
  # easter egg itself: kvpb.fr/404, kvpb.fr/503 both reach it directly, nothing behind them having actually
  # gone wrong — but only a real one. kvpb.fr/499 isn't a status HTTP itself ever defines, so it isn't one of
  # these digits either, and a request for it falls through to no route at all, same as any other address
  # nothing here answers to: a genuine 404, not a make-believe 499. public/*.html, Rails' own last resort —
  # if the error is this very page failing to render — no longer shares a single one of these addresses with
  # it, which is what once stood in front of every one of them
  #
  # A real status is whatever HttpStatusRegistry.error_codes currently says one is — read fresh every time,
  # not a fixed list typed out here once and left to go stale, so a code the registry only adds later starts
  # answering to this the very next day, no redeploy asked for. That class is where the fuller story of
  # where this comes from, and how it stays current, is told
  match "/:status", to: "errors#show", via: :all, constraints: ->( request ) { HttpStatusRegistry.error_codes.key?( request.path_info.delete_prefix( "/" ).to_i ) }
end

#	routes.rb
#	kvpb.fr
#
#	Karl V. P. B. `kvpb`	AKA Karl Thomas George West `ktgw`
#	+33 A BB BB BB BB		+1 (DDD) DDD-DDDD
#	local-part@domain
#
#	Copyright 2026 by Karl Vincent Pierre Bertin
#
#	Permission to use, copy, modify, and distribute this software and its documentation for any purpose and without fee is hereby granted, provided that the above copyright notice appear in all copies and that both that copyright notice and this permission notice appear in supporting documentation, and that the name of Karl Vincent Pierre Bertin not be used in advertising or publicity pertaining to distribution of the software without specific, written prior permission. Karl Vincent Pierre Bertin makes no representations about the suitability of this software for any purpose. It is provided "as is" without express or implied warranty.
