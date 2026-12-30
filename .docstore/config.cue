name: "p3doc"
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
