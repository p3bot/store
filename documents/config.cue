format: "docstore"
name: "p3doc"
kind: {
	name:      "document"
	extension: ".md"
	syntax:    "markdown"
}
fields: {
	status: {
		type: "enum"
		values: ["draft", "accepted", "decomposed", "superseded"]
	}
	summary: {
		type: "text"
	}
	tags: {
		type: "list"
	}
	produces: {
		type: "list"
	}
	related: {
		type: "relation"
	}
}
