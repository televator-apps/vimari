.PHONY: all deps test test-watch

all: deps

deps:
	npm ci

test:
	npm test

test-watch:
	npm test -- --watch
