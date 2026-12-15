# Pin npm packages by running ./bin/importmap

pin "application"
pin "@hotwired/turbo-rails", to: "turbo.min.js"
pin "@hotwired/stimulus", to: "stimulus.min.js"
pin "@hotwired/stimulus-loading", to: "stimulus-loading.js"
pin_all_from "app/javascript/controllers", under: "controllers"
# Stimulus controllers of the contexts (docs/adr/0006).
Rails.root.glob("app/contexts/*/ui/javascript/controllers").sort.each do |directory|
  pin_all_from directory.relative_path_from(Rails.root).to_s, under: "controllers"
end
