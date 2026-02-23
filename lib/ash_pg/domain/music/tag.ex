defmodule AshPg.Domain.Music.Tag do
  use Ash.Resource,
    otp_app: :ash_pg,
    domain: AshPg.Domain.Music,
    data_layer: AshPostgres.DataLayer

  attributes do
    uuid_v7_primary_key :id

    attribute :name, :string, allow_nil?: false, public?: true
    attribute :type, :string, allow_nil?: false, public?: true
  end

  relationships do
    has_many :artist_tags, AshPg.Domain.Music.ArtistTag
  end

  actions do
    read :list do
      primary? true
    end

    create :create do
      primary? true
      accept [:name, :type]
    end
  end

  postgres do
    table "tags"
    repo AshPg.Repo
  end
end
