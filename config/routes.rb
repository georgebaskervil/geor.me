# frozen_string_literal: true

Rails.application.routes.draw do
  compliance_doc = "https://compliance.geor.me/books/georme-compliance-documentation"

  get "/robustext", to: "robustext#index"
  get "/spaceshooter", to: "spaceshooter#index"
  get "/taskstack", to: "taskstack#index"
  get "/neudec", to: "neudec#index"
  get "/eclecticonapps", to: "eclecticonapps#index"
  get "/waveformer", to: "waveformer#index"
  get "/trigonometrica", to: "trigonometrica#index"
  get "/transformer", to: "transformer#index"
  get "/factorizer", to: "factorizer#index"
  get "/standingwaves", to: "standingwaves#index"
  get "/spherium", to: "spherium#index"
  get "/soundsnipper", to: "soundsnipper#index"
  get "/soundanalyser", to: "soundanalyser#index"
  get "/slope", to: "slope#index"
  get "/shm", to: "shm#index"
  get "/quadratica", to: "quadratica#index"
  get "/projectile", to: "projectile#index"
  get "/poweraid", to: "poweraid#index"
  get "/orbits", to: "orbits#index"
  get "/normalstats", to: "normalstats#index"
  get "/movie2xyt", to: "movie2xyt#index"
  get "/momentum", to: "momentum#index"
  get "/matrixtransformations", to: "matrixtransformations#index"
  get "/julia", to: "julia#index"
  get "/integra", to: "integra#index"
  get "/insult", to: "insult#index"
  get "/inequalityplotter", to: "inequalityplotter#index"
  get "/harmonograph", to: "harmonograph#index"
  get "/guitemplate", to: "guitemplate#index"
  get "/gradientor", to: "gradientor#index"
  get "/forces", to: "forces#index"
  get "/fgraph", to: "fgraph#index"
  get "/eyam", to: "eyam#index"
  get "/encryptor", to: "encryptor#index"
  get "/edemo", to: "edemo#index"
  get "/diffractor", to: "diffractor#index"
  get "/coloursquare", to: "coloursquare#index"
  get "/cipher", to: "cipher#index"
  get "/binomilator", to: "binomilator#index"
  get "/bayesometer", to: "bayesometer#index"
  get "/streaming/gta_optimised_video", to: "videos#gta_optimised", defaults: { format: :m3u8 }
  get "/streaming/mc_optimised_video", to: "videos#mc_optimised", defaults: { format: :m3u8 }
  get "/streaming/soapcarving_optimised_video", to: "videos#soapcarving_optimised", defaults: { format: :m3u8 }
  get "/streaming/subwaysurfers_optimised_video", to: "videos#subwaysurfers_optimised", defaults: { format: :m3u8 }
  get "/streaming/georlist_video", to: "videos#georlist", defaults: { format: :m3u8 }
  get "/streaming/libreverse_video", to: "videos#libreverse", defaults: { format: :m3u8 }
  get "/streaming/robustext_video", to: "videos#robustext", defaults: { format: :m3u8 }
  get "/streaming/spaceshooter_video", to: "videos#spaceshooter", defaults: { format: :m3u8 }
  get "/streaming/taskstack_video", to: "videos#taskstack", defaults: { format: :m3u8 }
  get "/streaming/home_control_panel_video", to: "videos#home_control_panel", defaults: { format: :m3u8 }
  get "/neudec", to: "neudec#index"
  get "/doomdisclaimer", to: redirect("#{compliance_doc}/page/doom-shareware-useage-disclaimer", status: 301)
  get "/posts", to: "posts#index"
  get "/posts/:id", to: "posts#show", as: :post
  # Serve original files for posts (e.g., PDFs)
  get "/posts/:id/file", to: "posts#file", as: :post_file
  get "/images", to: "images#index"
  get "/projects", to: "projects#index"
  get "/legal", to: redirect(compliance_doc, status: 301)
  get "/miscellaneous", to: "miscellaneous#index"
  get "/waveform", to: "waveform#index"
  get "/privacy", to: redirect("#{compliance_doc}/page/privacy-policy", status: 301)
  get "/licensing", to: redirect("#{compliance_doc}/page/licensing", status: 301)
  get "/credits", to: redirect("#{compliance_doc}/page/site-credits-page", status: 301)
  get "/data", to: "data#index"
  get "/dmca", to: redirect("#{compliance_doc}/page/dmca-policy", status: 301)

  get "/proxy/georlist", to: "proxy#georlist"
  get "/vite/*path", to: "vite_assets#show", format: false, constraints: { path: /.+/ }

  # Home Control Panel routes
  get "/homecontrolpanel", to: "home_control#index"
  get "/homecontrolpanel/manage", to: "home_control#manage"

  root "homepage#index"

  mount ActionCable.server => "/cable"

  # Define your application routes per the DSL in https://guides.rubyonrails.org/routing.html

  # API routes for live updates
  namespace :api do
    namespace :v1 do
      get "stats/live", to: "stats#live"
      get "stats/time_since", to: "stats#time_since"
      get "stats/current_day", to: "stats#current_day"
    end
  end

  # Reveal health status on /up that returns 200 if the app boots with no exceptions, otherwise 500.
  # Can be used by load balancers and uptime monitors to verify that the app is live.
  get "up" => "rails/health#show", as: :rails_health_check

  # Build SHA of the running image (public repo, so not sensitive). CI polls this to know the
  # new container is live before pruning old assets from B2.
  get "version", to: proc {
    [200, { "content-type" => "text/plain", "cache-control" => "no-store" }, [ENV.fetch("APP_BUILD_SHA", "").presence || "unknown"]]
  }
end
