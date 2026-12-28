name: "p3bot"
fields: {
	status: {
		type: "enum"
		values: ["draft", "accepted", "superseded"]
	}
	summary: {
		type: "text"
	}
	tags: {
		type: "list"
	}
	related: {
		type: "relation"
	}
}
