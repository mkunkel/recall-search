.PHONY: test bundle docker-build docker-run

test: bundle
	bundle exec rspec

bundle:
	bundle install

build:
	docker build -t recall-search .

dev:
	docker run --rm -p 3000:4567 recall-search
