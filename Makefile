.PHONY: deploy stop status

deploy:
	nomad job run nexterm_draft.nomad

stop:
	nomad job stop -purge $(basename nexterm_draft.nomad .nomad)

status:
	nomad job status $(basename nexterm_draft.nomad .nomad)
