defmodule Backend.Groups.Membership do
  use Ecto.Schema
  import Ecto.Changeset

  schema "group_members" do
    belongs_to :group, Backend.Groups.Group
    belongs_to :user, Backend.Accounts.User

    timestamps(type: :utc_datetime)
  end

  def changeset(membership, attrs) do
    membership
    |> cast(attrs, [:group_id, :user_id])
    |> validate_required([:group_id, :user_id])
    |> unique_constraint([:group_id, :user_id], message: "Você já participa deste grupo")
  end
end
