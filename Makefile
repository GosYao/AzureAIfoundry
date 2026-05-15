.PHONY: test lint run

test:
	python -m pytest

lint:
	python -m ruff check app tests

run:
	uvicorn app.main:app --reload --host 0.0.0.0 --port 8080
