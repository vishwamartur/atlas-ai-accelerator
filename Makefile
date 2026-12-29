.PHONY: lint test

lint:
	bash ./scripts/lint.sh

test:
	$(MAKE) -C verification test
