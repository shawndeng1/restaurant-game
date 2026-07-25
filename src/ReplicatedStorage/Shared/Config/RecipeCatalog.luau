--!strict

export type RecipeDefinition = {
	Id: string,
	Name: string,
	Ingredients: { string },
	CookTime: number,
	UnlockLevel: number,
	UnlockPrice: number,
	BasePrice: number,
	Quality: number,
	Color: Color3,
}

local recipes: { [string]: RecipeDefinition } = {
	Burger = table.freeze({
		Id = "Burger",
		Name = "Garden Burger",
		Ingredients = { "Bread", "Beef", "Lettuce" },
		CookTime = 8,
		UnlockLevel = 1,
		UnlockPrice = 0,
		BasePrice = 45,
		Quality = 1,
		Color = Color3.fromRGB(225, 157, 71),
	}),
	Pizza = table.freeze({
		Id = "Pizza",
		Name = "Sunset Pizza",
		Ingredients = { "Dough", "Cheese", "Tomato" },
		CookTime = 12,
		UnlockLevel = 3,
		UnlockPrice = 500,
		BasePrice = 75,
		Quality = 2,
		Color = Color3.fromRGB(231, 112, 69),
	}),
	Ramen = table.freeze({
		Id = "Ramen",
		Name = "Garden Ramen",
		Ingredients = { "Noodles", "Broth", "Mushroom" },
		CookTime = 18,
		UnlockLevel = 7,
		UnlockPrice = 1400,
		BasePrice = 130,
		Quality = 4,
		Color = Color3.fromRGB(244, 206, 102),
	}),
	Souffle = table.freeze({
		Id = "Souffle",
		Name = "Cloud Soufflé",
		Ingredients = { "Egg", "Cream", "Vanilla" },
		CookTime = 25,
		UnlockLevel = 12,
		UnlockPrice = 3500,
		BasePrice = 240,
		Quality = 7,
		Color = Color3.fromRGB(255, 226, 168),
	}),
}

return table.freeze(recipes)
