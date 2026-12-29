.PHONY: lint test

lint:
	./scripts/lint.sh

test:
	$(MAKE) -C verification
