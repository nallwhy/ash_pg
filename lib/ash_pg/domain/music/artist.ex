defmodule AshPg.Domain.Music.Artist do
  use Ash.Resource,
    otp_app: :ash_pg,
    domain: AshPg.Domain.Music,
    data_layer: AshPostgres.DataLayer,
    extensions: [AshArchival.Resource, AshPaperTrail.Resource]

  attributes do
    uuid_v7_primary_key :id

    attribute :name, :string,
      allow_nil?: false,
      public?: true,
      description: "The name of the artist"

    attribute :bio, AshPg.Domain.Music.ArtistBio, allow_nil?: true, public?: true

    create_timestamp :created_at
    update_timestamp :updated_at
  end

  relationships do
    belongs_to :label, AshPg.Domain.Music.Label, public?: true

    many_to_many :albums, AshPg.Domain.Music.Album,
      through: AshPg.Domain.Music.ArtistAlbum,
      public?: true

    has_many :artist_albums, AshPg.Domain.Music.ArtistAlbum

    has_many :artist_tags, AshPg.Domain.Music.ArtistTag

    many_to_many :genre_tags, AshPg.Domain.Music.Tag,
      through: AshPg.Domain.Music.ArtistTag,
      filter: expr(type == "genre")

    many_to_many :mood_tags, AshPg.Domain.Music.Tag,
      through: AshPg.Domain.Music.ArtistTag,
      filter: expr(type == "mood")

    # 이슈 #2577 재현: no_attributes? + or + parent() 조합 시 카르테시안 곱 발생
    # sort가 있어야 lateral subquery에 __order__ (row_number)가 생성되고,
    # DISTINCT에 __order__가 포함되어 중복 제거가 실패한다.
    has_many :all_tags, AshPg.Domain.Music.Tag do
      no_attributes? true
      sort :id

      filter expr(
               parent(genre_tags.id) == id or
                 parent(mood_tags.id) == id
             )
    end
  end

  actions do
    read :list do
      primary? true
    end

    create :create do
      primary? true
      accept [:name, :bio]
      argument :albums, {:array, :map}

      change manage_relationship(:albums, type: :create)
    end

    update :update do
      primary? true
      accept [:name, :bio]
    end

    destroy :delete do
      primary? true
    end
  end

  aggregates do
    sum :studio_copies_sold, [:albums], :copies_sold do
      filter expr(type == :studio)
    end
  end

  resource do
    base_filter expr(is_nil(archived_at))
  end

  postgres do
    table "artists"
    repo AshPg.Repo
    base_filter_sql "(archived_at IS NULL)"
  end

  archive do
    archive_related [:artist_albums]
  end

  paper_trail do
    primary_key_type :uuid_v7
    change_tracking_mode :snapshot
    store_action_name? true
    ignore_attributes [:created_at, :updated_at]
  end
end
