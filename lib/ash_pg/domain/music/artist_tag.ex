defmodule AshPg.Domain.Music.ArtistTag do
  use Ash.Resource,
    otp_app: :ash_pg,
    domain: AshPg.Domain.Music,
    data_layer: AshPostgres.DataLayer

  attributes do
    uuid_v7_primary_key :id
  end

  relationships do
    belongs_to :artist, AshPg.Domain.Music.Artist, allow_nil?: false
    belongs_to :tag, AshPg.Domain.Music.Tag, allow_nil?: false
  end

  identities do
    identity :unique_artist_tag, [:artist_id, :tag_id]
  end

  actions do
    read :list do
      primary? true
    end

    create :create do
      primary? true
      accept []
    end
  end

  postgres do
    table "artist_tags"
    repo AshPg.Repo
  end
end
