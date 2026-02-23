defmodule AshPg.Domain.Music.AllTagsBugReproTest do
  use AshPg.DataCase, async: true

  alias AshPg.Domain.Music

  # Issue: https://github.com/ash-project/ash/issues/2577
  #
  # When multiple parent() references are combined with `or` in a no_attributes? true
  # relationship, the lateral join's DISTINCT fails to deduplicate rows.
  #
  # Example relationship:
  #   has_many :all_tags, Tag do
  #     no_attributes? true
  #     sort :id
  #     filter expr(parent(genre_tags.id) == id or parent(mood_tags.id) == id)
  #   end
  #
  # Root cause: the lateral join executes once per genre_tag row, and each execution
  # computes row_number() OVER (ORDER BY id) AS __order__.
  # If a mood_tag's id falls between two genre_tag ids:
  #   - 1st lateral execution (genre1): mood_tag's __order__ = 2
  #   - 2nd lateral execution (genre2): mood_tag's __order__ = 1
  # Since DISTINCT includes __order__, the two rows are treated as distinct -> dedup fails.
  #
  # Reproduction: create tags in genre1 -> mood -> genre2 order so that mood_tag's
  # uuid_v7 id falls between the two genre_tag ids. Process.sleep(2) ensures ordering.

  test "all_tags: mood_tag id interleaved between genre_tag ids causes duplicate rows" do
    artist = Ash.Seed.seed!(Music.Artist, %{name: "bug-repro-artist"})

    genre_tag_1 = Ash.Seed.seed!(Music.Tag, %{name: "rock", type: "genre"})
    Process.sleep(2)
    mood_tag = Ash.Seed.seed!(Music.Tag, %{name: "happy", type: "mood"})
    Process.sleep(2)
    genre_tag_2 = Ash.Seed.seed!(Music.Tag, %{name: "jazz", type: "genre"})

    # Precondition: genre1.id < mood.id < genre2.id
    assert genre_tag_1.id < mood_tag.id, "precondition failed: genre_tag_1.id >= mood_tag.id"
    assert mood_tag.id < genre_tag_2.id, "precondition failed: mood_tag.id >= genre_tag_2.id"

    Enum.each([genre_tag_1, mood_tag, genre_tag_2], fn tag ->
      Ash.Seed.seed!(Music.ArtistTag, %{artist_id: artist.id, tag_id: tag.id})
    end)

    %{all_tags: all_tags} = Ash.load!(artist, :all_tags)
    tag_ids = Enum.map(all_tags, & &1.id)

    # With the bug, mood_tag is returned twice (4 instead of 3)
    assert length(all_tags) == 3,
           "bug reproduced (#2577): expected 3, got #{length(all_tags)}. " <>
             "duplicate ids: #{inspect(tag_ids -- Enum.uniq(tag_ids))}"

    assert tag_ids == Enum.uniq(tag_ids),
           "duplicate tag ids: #{inspect(tag_ids -- Enum.uniq(tag_ids))}"
  end
end
