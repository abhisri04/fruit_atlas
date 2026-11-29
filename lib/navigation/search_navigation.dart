import 'package:flutter/material.dart';

import '../models/category.dart';
import '../models/challenge.dart';
import '../models/district.dart';
import '../models/fruit.dart';
import '../models/experience.dart';
import '../models/item.dart';
import '../models/jyotirlinga.dart';
import '../models/indian_dish.dart';
import '../models/indian_drink.dart';
import '../models/search_result.dart';
import '../models/book.dart';
import '../services/global_search_service.dart';
import '../screens/discover/category_details_page.dart';
import '../screens/district/district_details_page.dart';
import '../screens/fruit/fruit_details_page.dart';
import '../screens/birds/bird_detail_page.dart';
import '../screens/brews/brew_detail_page.dart';
import '../screens/night_sky/sky_detail_page.dart';
import '../screens/phrases/phrases_page.dart';
import '../screens/spices/spice_detail_page.dart';
import '../screens/heritage/heritage_detail_page.dart';
import '../screens/mixed_drinks/mixed_drink_detail_page.dart';
import '../screens/nuts/nut_detail_page.dart';
import '../screens/fruit/variety_details_page.dart';
import '../screens/experience/experience_details_page.dart';
import '../screens/jyotirlinga/jyotirlinga_details_page.dart';
import '../screens/challenge/checklist_item_details_page.dart';
import '../screens/dishes/indian_dishes_page.dart';
import '../screens/drinks/indian_drinks_page.dart';
import '../screens/books/book_detail_page.dart';
import 'challenge_navigation.dart';

Future<void> openSearchResult(
  BuildContext context,
  SearchResult result,
  GlobalSearchService search,
) async {
  final target = result.destination;
  final challenge = search.challenges
      .where((c) => c.id == result.challengeId)
      .firstOrNull;
  if (target is Challenge && target.status == 'active') {
    await openChallenge(context, target);
    return;
  }
  final category = search.categories
      .where((c) => c.id == result.categoryId)
      .firstOrNull;
  final Widget? page = switch (target) {
    Category c => CategoryDetailsPage(
      category: c,
      challenges: search.challenges,
    ),
    Challenge _ when category != null => CategoryDetailsPage(
      category: category,
      challenges: search.challenges,
    ),
    Fruit f => FruitDetailsPage(fruit: f, states: search.states),
    FruitVariety v when result.parent is Fruit => VarietyDetailsPage(
      variety: v,
      fruit: result.parent as Fruit,
      states: search.states,
    ),
    JyotirlingaSite site => JyotirlingaDetailsPage(site: site),
    Experience experience => ExperienceDetailsPage(experience: experience),
    District district => DistrictDetailsPage(district: district),
    IndianDish dish when search.dishesCatalogue != null => DishDetailPage(
      catalogue: search.dishesCatalogue!,
      dishes: search.dishesCatalogue!.dishes,
      initialIndex: search.dishesCatalogue!.dishes.indexWhere(
        (value) => value.id == dish.id,
      ),
    ),
    IndianDrink drink when search.drinksCatalogue != null => DrinkDetailPage(
      catalogue: search.drinksCatalogue!,
      drink: drink,
    ),
    Book book => BookDetailPage(book: book),
    Item item when challenge?.presentationType == 'nut_atlas' => NutDetailPage(
      nutId: item.id,
    ),
    Item item when challenge?.presentationType == 'phrase_book' => LanguagePage(
      languageId: item.id,
    ),
    Item item when challenge?.presentationType == 'spice_atlas' =>
      SpiceDetailPage(spiceId: item.id),
    Item item when challenge?.presentationType == 'night_sky' => SkyDetailPage(
      sightId: item.id,
    ),
    Item item when challenge?.presentationType == 'bird_list' => BirdDetailPage(
      birdId: item.id,
    ),
    Item item when challenge?.presentationType == 'heritage_trail' =>
      HeritageDetailPage(siteId: item.id),
    Item item when challenge?.presentationType == 'brew_atlas' =>
      BrewDetailPage(brewId: item.id),
    Item item when challenge?.presentationType == 'drink_maker' =>
      MixedDrinkDetailPage(drinkId: item.id),
    Item item when challenge != null => ChecklistItemDetailsPage(
      challenge: challenge,
      item: item,
    ),
    SubItem _
        when challenge?.presentationType == 'phrase_book' &&
            result.parent is Item =>
      LanguagePage(languageId: (result.parent as Item).id),
    SubItem _
        when challenge?.presentationType == 'nut_atlas' &&
            result.parent is Item =>
      NutDetailPage(nutId: (result.parent as Item).id),
    SubItem _ when challenge != null && result.parent is Item =>
      ChecklistItemDetailsPage(
        challenge: challenge,
        item: result.parent as Item,
      ),
    _ => null,
  };
  if (page != null) {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => page));
  }
}
